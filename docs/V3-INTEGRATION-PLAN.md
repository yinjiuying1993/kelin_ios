# V3 传艺 / 问艺 iOS 开发计划

本文是 **`3_ios/` 工程** 在 [`v3-ios-integration.md`](../../0_kelin/1_ios_pd/v3-ios-integration.md) 约束下的**实施计划**（任务拆分、依赖、验收）。技术索引见 [DEVELOPMENT.md](./DEVELOPMENT.md)。  
**不替代** 产品契约；字段与错误码以联调文档与 live 响应为准。App **不校验** OpenAPI SHA-256。

| 项 | 值 |
| :--- | :--- |
| 契约参考 SHA | `ad4c59911ef790b140265754106ec31dda1bc6038021c4ab18ed439751daa8e5`（仅对照） |
| 服务端库版本 | `20261104_0128` |
| 联调 API | 默认本机 `http://192.168.100.212:8000`（见 `Debug.xcconfig`） |
| 通用联调 | [`ios-integration.md`](../../0_kelin/1_ios_pd/ios-integration.md)（登录、信封、进程） |

**范围**：传艺 + 问艺 API 接入、替换 sample 数据、错误与幂等、与现有 UI 对接。  
**范围外**：房间 / 聊天 / 记忆 / 串门 / 鉴定改动；`/api/v1/v3/*`；App 内支付；`ops/craft-redeem`；推送。

**执行原则**（与仓库约定一致）：

- 一次只做一个 **`V3-Txx`**；完成编译与约定单测后停止，由人工真机联调验收再取下一任务。
- 不修改 `0_kelin/`、`1_plan/`、`4_server/`；服务端状态不以本机为准。
- 联调前确认对方 **api + worker** 已重启；测积分 / 帮助次数前确认 **worker 在跑**。

---

## 1. 现状基线（2026-11）

| 模块 | UI / 导航 | 远程 API |
| :--- | :--- | :--- |
| 传艺 Tab | ✅ `CraftView`、教一项、详情、兑换、**技能自测页** | ❌ 无 `CraftService` / DTO |
| 问艺 Tab | ✅ 提问、寻访、解答、评价、全部问答、问答详情、精灵公开详情 | ❌ 无 `AskService` / DTO |
| 网络栈 | ✅ `APIClient`、信封、`client_id` 模式（聊天等） | 需扩展 Endpoint + 错误码 |
| 数据 | `CraftBoard.sample`、`AskBoard.sample` 等 | 联调后删除或仅 `#Preview` 使用 |

已有 UI 路由见 `AppRouter` 的 `CraftRoute` / `AskRoute`；接 API 时优先 **ViewModel 或 Host 注入 Service**，避免在 View 内直接 `URLSession`。

---

## 2. 任务总览与依赖

```mermaid
flowchart TD
  T01[V3-T01 契约与 DTO 基座]
  T02[V3-T02 错误码与 client_id]
  T03[V3-T03 精灵门禁]
  T04[V3-T04 传艺列表与总蕴]
  T05[V3-T05 创建与教一项]
  T06[V3-T06 详情保存可见性删除]
  T07[V3-T07 自测 ticket/turns]
  T08[V3-T08 兑换资格]
  T11[V3-T11 提问与匹配流]
  T12[V3-T12 最近与全部列表]
  T13[V3-T13 详情追问]
  T14[V3-T14 评价]
  T15[V3-T15 精灵公开详情]
  T20[V3-T20 联调清单 1-10]
  T01 --> T02 --> T03
  T03 --> T04 --> T05 --> T06 --> T07 --> T08
  T03 --> T11 --> T12 --> T13 --> T14
  T13 --> T15
  T08 --> T20
  T14 --> T20
  T15 --> T20
```

建议严格按 **`v3-ios-integration.md` 开头 1–10 步** 做端到端联调；开发顺序可并行 **传艺链（T04–T08）** 与 **问艺链（T11–T15）**，但 **T01–T03 必须先完成**。

---

## 3. 阶段 A：基础设施

### V3-T01｜契约与 DTO 基座

**目标**：为传艺 / 问艺建立可 strict 解码的 DTO 与 Endpoint 工厂，不接 UI。

**交付**：

- `Kelin/Services/API/DTO/CraftDTO.swift`、`AskDTO.swift`（按文档 §2、§3 字段；UUID 字符串；列表分页 `next_cursor` / `has_more`）。
- `APIEndpoint` 静态工厂：路径前缀 `/craft/...`、`/ask/...`、`/spirits/{id}/public`；**DELETE 技能带 JSON body**。
- `KelinTests/`：fixture JSON 解码测试（可从 `4_server/fixtures` 拷贝样例到测试 bundle，或内联最小 JSON）；**未知键导致解码失败** 用例各 1 条。

**验收**：`xcodebuild build` 成功；相关 `xcodebuild test`（仅 KelinTests、无 Simulator 依赖项）通过。

---

### V3-T02｜错误码与幂等

**目标**：V3 错误在 UI 可映射；写操作可存 `client_id` 重放。

**交付**：

- `APIErrorMapper`：`ASK_CLOSED`、`MODERATION_REJECTED`（及文档 §1 表内已有码的缺口）。
- `ErrorCopy` / 展示文案：不暴露英文 `message`。
- 轻量 **`ClientIDStore`**（或复用现有出站规则）：按动作键持久化 UUID；与 Chat 的 `client_message_id` 策略一致。
- 422 `INVALID_INPUT` 时解析 `error.details.field` → 传艺表单字段高亮（`title` / `keywords` / `detail` / `reference_links` 映射到 UI 标签）。

**验收**：单测覆盖 code → `AppError`；手动构造 409 `IDEMPOTENCY_IN_PROGRESS` 重试策略（`retryable`）。

---

### V3-T03｜精灵门禁

**目标**：无精灵时不进入传艺 / 问艺 Tab 或展示引导；有精灵才发 V3 请求。

**交付**：

- 在 `RootView` / `CraftHostView` / `AskHostView` 或会话层读取 bootstrap / spirit 是否存在（沿用现有 `SpiritSession` / snapshot）。
- 404 `NOT_FOUND`（无精灵）与空列表区分：不传艺 UI 假数据冒充成功。

**验收**：未孵化账号看不到可操作的传艺 / 问艺写入口（或明确空态 + 去创建精灵）。

---

## 4. 阶段 B：传艺（§2）

### V3-T04｜技能列表与总蕴

**接口**：`GET /api/v1/craft/skills?cursor=`

**交付**：

- `CraftService.listSkills(cursor:)` → 域模型；`total_points` 驱动 `CraftView` 总蕴与 **`max(0, 1000 - total_points)`** 兑换差额（禁止用单技能 `points_to_next`）。
- 分页：cursor 原样回传；换页失败 `INVALID_CURSOR` 清空 cursor 重拉。
- 替换 `CraftBoard.sample` 列表数据源。

**联调步骤**：文档第 1 步（空列表、总分 0）。

---

### V3-T05｜创建技能

**接口**：`POST /api/v1/craft/skills`

**交付**：

- `TeachSkillView` 提交：`title`、`keywords[]`、`description`、`reference_links[]`、`client_id`；成功后 push 详情或 pop 回列表。
- 幂等：同 `client_id` 同内容 → 同 `id`；换内容 409。
- 校验失败展示 `details.field`。

**联调步骤**：文档第 2 步。

---

### V3-T06｜详情、保存、可见性、删除

**接口**：`GET/PATCH .../craft/skills/{id}`、`POST .../visibility`、`DELETE .../body`

**交付**：

- `CraftSkillDetailView` 拉详情；保存 PATCH 带新 `client_id`；公开 / 私密；删除后 pop。
- **DELETE 必须带 body**（确认 `APIClient` 未丢弃 body）。
- 删除后列表刷新；不本地伪造积分。

**联调步骤**：文档第 3 步；第 9–10 步中的私密 / 删除部分（主人侧）。

---

### V3-T07｜自测

**接口**：`POST .../self-test`（无 body）、`POST /api/v1/craft/self-test/turns`

**交付**：

- `CraftSelfTestView`：开始时拿 `ticket` / `expires_at`；发送句子带 `ticket` + `text`（1–500 字）；**不**在请求里带历史（服务端不存会话）。
- 展示 `reply`；未配模型时断言内容为 **`自测回复`** 但不写死为产品文案常量。
- 过期 ticket → 404，提示重新开始自测。
- 移除或降级本地 `reply(for:)` 演示逻辑。

**联调步骤**：文档第 4 步。

---

### V3-T08｜兑换资格

**接口**：`GET /api/v1/craft/redeem`

**交付**：

- `CraftRedeemView` 只读 `eligible` / `total_points` / `redeemed`；够格仅「联系客服」，无支付 / ops 调用。

**联调步骤**：文档第 7 步（主人侧，worker 运行后）。

---

## 5. 阶段 C：问艺（§3）

### V3-T11｜提交问题与匹配流

**接口**：`POST /api/v1/ask/questions`

**交付**：

- `AskQuestionView` → 提交后根据 `matched` / `question` 导航：成功有 `turns` 进解答；**`matched == false` 成功空态**，不自动重试、不换 `client_id`。
- `AskMatchingView`：可保留动画，但以 API 结果为准结束。
- `AskAnswerView`：用 `question` 对象渲染首轮，不用 sample question 字符串。

**联调步骤**：文档第 5 步（需第二账号或测试精灵）。

---

### V3-T12｜最近三条与全部记录

**接口**：`GET .../ask/questions/recent`、`GET .../ask/questions?view=all|rated|unrated`

**交付**：

- `AskView` ← recent（最多 3，**无 cursor**；路径字面量 `recent`）。
- `AskAllQuestionsView` ← 分页 + 筛选；换 `view` 丢 cursor；列表项**无 turns**。
- 排序以服务端为准，客户端不重排。

**联调步骤**：文档第 6 步（列表部分）。

---

### V3-T13｜详情与追问

**接口**：`GET .../ask/questions/{id}`、`POST .../turns`

**交付**：

- `AskQuestionDetailView` ← 详情含完整 `turns`。
- `AskAnswerView` 追问：append 用户句 + `reply`；409 `ASK_CLOSED` 已评价拦截。
- 追问成功后可选再拉详情以保证一致。

**联调步骤**：文档第 6 步（追问部分）。

---

### V3-T14｜评价

**接口**：`POST .../ask/questions/{id}/rating`

**交付**：

- `AskReviewView`：`不满意` / `满意` / `非常满意` + `client_id`；**不在客户端加 5/10 分**。
- 重复评价显示第一次等级；成功后刷新列表 / 详情。
- 移除仅 UI 演示的提交假成功（若有）。

**联调步骤**：文档第 6–7 步（worker 跑完后主人侧分数 / 帮助次数）。

---

### V3-T15｜精灵公开详情

**接口**：`GET /api/v1/spirits/{spirit_id}/public`

**交付**：

- `AskSpiritDetailView`：仅 `name`、`help_count`、`skills[{title,rank_name}]`；无描述 / id / 积分。
- 问答详情点精灵名时带 **真实 spirit UUID**（从问艺记录或详情字段来，禁止长期用演示字符串 id）。

**联调步骤**：文档第 8、10 步（公开页 skills 空但 help_count 仍在）。

---

## 6. 阶段 D：联调收尾

### V3-T20｜端到端联调清单（文档 1–10 步）

**目标**：在真机 + 本机 API 上跑通全文 **「建议对接口的顺序」**，并记录 `request_id`。

**交付**：

- 人工填写验收结果（可不进仓库；若需要记录由负责人维护 `1_plan` 台账）。
- 失败时回传：HTTP 状态、`error.code`、`request_id`、路径（不含正文 / token）。

**必测 corner cases**：

| # | 场景 | 期望 |
| :---: | :--- | :--- |
| 9 | 技能改私密后再提问 | `matched false`，`question null` |
| 10 | 删除技能 | 主人列表空；公开页 `skills` 空 |
| — | 再评一次 | 返回首次等级 |
| — | stub 模型 | 自测 / 问艺回复不为 UI 固定文案依赖 |
| — | worker 停 | 评价成功但分数暂不变（文档说明，不客户端造假） |

---

### V3-T21｜清理与文档同步（可选）

- `#Preview` 与 DEBUG 保留 sample；Release 路径无假数据。
- 更新 [DEVELOPMENT.md](./DEVELOPMENT.md) 的「实现 checklist」勾选状态。
- **不**调用 `/api/v1/v3/*`；确认 Release 无联调 IP 硬编码泄露。

---

## 7. 非目标与风险

| 非目标 | 说明 |
| :--- | :--- |
| `GET /ask/helped` UI | 问艺首页已去掉「它帮过的」；接口可后续单独入口 |
| 留言 / 信笺 POST | 评价页无留信；详情页信笺仅为历史展示 mock |
| 技能 slug | 响应无 slug，禁止客户端展示或请求 |
| 客户端入账 | 积分 / 帮助次数仅服务端 + worker |

| 风险 | 缓解 |
| :--- | :--- |
| 本机 IP 变化 | 同步 `Debug.xcconfig` + ATS |
| UserDefaults 仍选「云端」 | 设置切回「本机」或清 App 数据 |
| DTO 与服务端字段漂移 | 调试保留原始 JSON；对照 fixture |
| 双账号问艺联调 | 提前准备两只精灵 / 两 JWT |

---

## 8. 推荐迭代顺序（给排期）

| 迭代 | 任务 | 可演示能力 |
| :--- | :--- | :--- |
| 1 | T01 → T02 → T03 | 能发通 V3 请求、错码正确 |
| 2 | T04 → T05 → T06 | 传艺 CRUD 闭环 |
| 3 | T07 → T08 | 自测 + 兑换资格 |
| 4 | T11 → T12 | 提问 + 列表 |
| 5 | T13 → T14 → T15 | 多轮 + 评价 + 公开精灵 |
| 6 | T20 → T21 | 全链路联调签字 |

---

## 9. 与 `1_plan` 的关系

本文件位于 **`3_ios/docs/`**，供 iOS 机实施与 AI 任务上下文使用。若需纳入仓库总控 **`Ixx-Txx`** 阶段卡，由项目负责人从本文 **V3-Txx** 映射拆条写入 `1_plan/v1_phases_ios/`（本计划 **不自动** 修改 `1_plan/STATUS.md`）。
