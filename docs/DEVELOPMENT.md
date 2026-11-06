# 刻灵 iOS 开发说明

本文面向 **`3_ios/` 工程** 的日常开发与 V3 传艺 / 问艺联调。产品契约与对接顺序以仓库内权威文档为准，本文做 iOS 侧索引、环境说明与实现落点。

| 文档 | 路径 | 范围 |
| :--- | :--- | :--- |
| 通用联调（登录、Base URL、信封、房间/聊天/记忆等） | `0_kelin/1_ios_pd/ios-integration.md` | 非传艺 / 问艺 |
| V3 传艺 / 问艺契约 | `0_kelin/1_ios_pd/v3-ios-integration.md` | 本文第 4–5 节与之对齐 |
| Fixture OpenAPI 指纹（参考，App 不校验） | `4_server/fixtures/manifest.json` → `openapi_sha256` | 变更对照用 |

当前 V3 状态（以产品文档为准）：人工验收已通过，**待 iOS 与服务端联调**；库版本 `20261104_0128`。业务路由已接通。**不要调用** `/api/v1/v3/*`（501）。无传艺 / 问艺推送，无 App 内支付。

---

## 1. 工程与环境

### 1.1 目录

| 路径 | 说明 |
| :--- | :--- |
| `Kelin/App/` | 入口、`AppRouter`、`RootView`、会话装配 |
| `Kelin/Config/` | `AppConfig`、`Debug.xcconfig`、`APIServerPreference` |
| `Kelin/Services/API/` | `APIClient`、`APIEndpoint`、DTO、Mapper、错误映射 |
| `Kelin/Features/Craft/` | 传艺 UI 与展示模型（**API 层待接**） |
| `Kelin/Features/Ask/` | 问艺 UI 与展示模型（**API 层待接**） |
| `KelinTests/` | 单元测试（不含模拟器 UI 测试） |

### 1.2 请求地址

- 编译期默认：`Kelin/Config/Debug.xcconfig` → `API_BASE_URL`（当前默认 **本机** `http://192.168.100.212:8000`）。
- 运行时：`APIClient` 通过 `APIServerPreference.baseURL(fallback: config.apiBaseURL)` 解析；用户在设置里切换「本机 / 云端」后写入 `UserDefaults` 键 `kelin.apiServerPreset`，会覆盖仅编译期默认。
- 业务路径前缀：`{API_BASE_URL}/api/v1/...`；探活：`{API_BASE_URL}/health/live`。

详见 `ios-integration.md` §1（ATS、`Authorization: Bearer` RS256、`X-Request-ID` 等）。

### 1.3 ATS

`Kelin/Config/Debug-Info.plist` 已为联调 IP 配置 HTTP 例外（含 `192.168.100.212`）。真机换 IP 时需同步改 `API_BASE_URL` 与 plist 例外域。

### 1.4 构建

```bash
cd 3_ios
xcodebuild -project Kelin.xcodeproj -scheme Kelin -configuration Debug \
  -destination 'generic/platform=iOS' \
  -derivedDataPath /tmp/kelin-dd CODE_SIGNING_ALLOWED=NO build
```

模拟器 / 真机 UI 验收由人工执行；AI 交付不宣称已通过模拟器测试。

---

## 2. 导航与模块（当前实现）

底栏三 Tab：**房间 | 传艺 | 问艺**（`RoomTab` + `ZStack` 切换，非 `TabView`，见 `RootView`）。

| Tab | 导航栈 | 路由枚举 | 说明 |
| :--- | :--- | :--- | :--- |
| 房间 | `router.path` | `Route` | 房间、`NavigationStack` 进聊天等 |
| 传艺 | `router.craftPath` | `CraftRoute` | 教一项本事、技能详情、积分兑换 |
| 问艺 | `router.askPath` | `AskRoute` | 提问、寻访、解答、评价、全部问答、问答详情、精灵详情 |

`AppRouter.select(_: RoomTab)` **只改 Tab**，不把传艺 / 问艺路由 push 到房间栈。

传艺 / 问艺子页数据目前多为 **`CraftBoard.sample` / `AskHistoryBoard.sample` 等本地演示**；接 API 后应替换为 Service + 域模型，保留 UI 层回调形状（`onBack` / `pushCraft` / `pushAsk`）。

问艺首页已 **去掉「它帮过的」入口**；`GET /api/v1/ask/helped` 仍可在后续设置或其它入口对接（见 V3 文档 §3.7）。

---

## 3. 网络层约定（与现有功能一致）

传艺 / 问艺应 **复用** 现有栈，不要另起一套 HTTP 客户端。

1. **Endpoint**：在 `APIEndpoint` 增加 `static func` 工厂（路径、`GET`/`POST`/`PATCH`/`DELETE`、body、超时）。`DELETE` 带 JSON body 的技能删除需显式设置 `httpBody`（见 V3 §2.6）。
2. **DTO**：`Kelin/Services/API/DTO/`，解码策略与现网一致——**未知字段按 422 处理**；调试阶段保留原始 JSON。建议 `CodingKeys` 严格，多余键走 `DecodingError` 并在日志中带 `request_id`。
3. **Mapper**：`Kelin/Services/API/Mappers/`，`DTO →` 域类型 / UI 模型；不把 slug 展示或请求（响应无 skill slug）。
4. **Service**：`protocol` + `API*` 实现 + 测试用 Mock，注入 `AppEnvironment` / `SpiritSession`（参照 `APIChatService`）。
5. **Envelope**：成功 `ok == true`，业务在 `data`；失败看 `error.code`，**不要把英文 `message` 直接给用户**（`APIErrorMapper` → `AppError` → `ErrorCopy`）。
6. **`client_id`**：用户确认该次操作时生成 UUID；失败 / 超时 / 杀进程 **原样重放**；新动作新 UUID。同一 `client_id` 换 body → `409 IDEMPOTENCY_CONFLICT`（已在 `APIErrorMapper` 映射）。

接 V3 时建议在 `APIErrorMapper` 补充：

| `error.code` | 建议 `AppError` / UI |
| :--- | :--- |
| `ASK_CLOSED` | 已评价，禁止追问（409） |
| `MODERATION_REJECTED` | 审核未通过 |
| `NOT_IMPLEMENTED` | 仅误调 `/v3/*` 时使用 |

### 3.1 本机 Stub 文案（勿写进正式 UI）

未配真实模型时，服务端固定返回 **`自测回复`**（传艺自测）、**`问艺回复`**（问艺）。联调时用于断言，**不要**把这些字符串当作产品文案写死。配置模型后以模型内容为准。

评分成功后，主人侧 **总分 / 帮助次数** 由 **worker** 异步入账；评价接口返回时列表可能尚未更新，应 **刷新** `GET /craft/skills`、`GET /craft/redeem` 等，**禁止在客户端心算 +5 / +10**。

---

## 4. 传艺 API（iOS 对接要点）

完整字段与示例见 **`v3-ios-integration.md` §2**。前提：已有精灵（`POST /spirits`），否则传艺接口 404。

| 能力 | 方法 | 路径 | iOS 落点建议 |
| :--- | :--- | :--- | :--- |
| 创建技能 | POST | `/api/v1/craft/skills` | `TeachSkillView` 提交 |
| 列表 | GET | `/api/v1/craft/skills?cursor=` | `CraftView` 列表 + 总蕴 |
| 详情 | GET | `/api/v1/craft/skills/{craft_id}` | `CraftSkillDetailView` |
| 保存 | PATCH | `/api/v1/craft/skills/{craft_id}` | 详情页保存 |
| 公开 / 私密 | POST | `/api/v1/craft/skills/{craft_id}/visibility` | 收回秘传 |
| 删除 | DELETE | `/api/v1/craft/skills/{craft_id}` + body | 详情页删除 |
| 自测开始 | POST | `/api/v1/craft/skills/{craft_id}/self-test` | 详情自测 |
| 自测一句 | POST | `/api/v1/craft/self-test/turns` | 自测对话（**无服务端历史**，客户端自行排 UI） |
| 兑换资格 | GET | `/api/v1/craft/redeem` | `CraftRedeemView` |

**积分与兑换 UI**

- 页顶「距兑换还差」：`max(0, 1000 - total_points)`，**不是**单技能 `points_to_next`。
- `total_points == 0` 时 `rank_name == null`，`points_to_next == 1`。
- 兑换仅只读资格；够了只做「联系客服」，**无**客户端兑付 / 支付 / `ops/craft-redeem`。

**写入校验**（422，`details.field`）：`title`、`keywords`、`description`（对应 body 的 `description`）、`reference_links` — 见 V3 表。

---

## 5. 问艺 API（iOS 对接要点）

完整字段见 **`v3-ios-integration.md` §3**。提问者须已有精灵；问自己的精灵按 **404** 处理。

| 能力 | 方法 | 路径 | iOS 落点建议 |
| :--- | :--- | :--- | :--- |
| 提交问题 | POST | `/api/v1/ask/questions` | `AskQuestionView` → 匹配 / 解答流 |
| 最近三条 | GET | `/api/v1/ask/questions/recent` | `AskView` 最近提问 |
| 全部记录 | GET | `/api/v1/ask/questions?view=all\|rated\|unrated&cursor=` | `AskAllQuestionsView` |
| 详情 | GET | `/api/v1/ask/questions/{question_id}` | `AskQuestionDetailView` |
| 追问 | POST | `/api/v1/ask/questions/{question_id}/turns` | 解答页追问（已评价 → `ASK_CLOSED`） |
| 评价 | POST | `/api/v1/ask/questions/{question_id}/rating` | `AskReviewView` |
| 精灵公开详情 | GET | `/api/v1/spirits/{spirit_id}/public` | `AskSpiritDetailView` |

**行为要点**

- `matched == false` 且 `question == null` 为 **成功**，不要自动换精灵或换新 `client_id` 重试。
- 列表项 **无 `turns`**；完整多轮对话拉详情。历史只含 **已有 spirit 回复** 的记录。
- `rank_name` 为 **开聊快照**，不随对方当前积分变。
- 评价枚举仅：`不满意` / `满意` / `非常满意`；重复评价返回 **第一次** 的等级。
- 路径字面量 **`recent`**，不要当成 `question_id`。

**入账（仅联调对照，App 不结算）**

| 评价 | 该技能积分 | 帮助次数 |
| :--- | :--- | :--- |
| 不满意 | +0 | +1 |
| 满意 | +5 | +1 |
| 非常满意 | +10 | +1 |

---

## 6. 职称对照

列表 / 详情以 API 的 `rank_name`、`points_to_next`、`at_max_rank` 为准。阈值表见 **`v3-ios-integration.md` §4**。问艺记录上的职称为快照，不用主人当前分重算。

---

## 7. 推荐联调顺序

与 **`v3-ios-integration.md`** 开头清单一致，iOS 侧建议按序打通 Service + UI：

1. 已有精灵 → `GET /craft/skills` 空列表、总分 0。
2. `POST /craft/skills` → 幂等 / 409 冲突。
3. 列表、详情、`PATCH` 保存。
4. 自测 ticket + turns（断言 `自测回复`）。
5. 另一账号 `POST /ask/questions`（`matched`、`spirit_name`）。
6. recent / 全部 / 详情 / 追问 / 评价。
7. **确认 worker 运行** → 主人技能分、`GET /craft/redeem`、`GET /ask/helped`。
8. 提问者 `GET /spirits/{id}/public`（仅标题 + 职称）。
9. 技能改私密 → 新问题 `matched == false`。
10. 删除技能 → 主人列表空；公开页 `skills` 空，帮助次数仍在。

联调前：服务端改代码后重启 **api** 与 **worker**（见 `ios-integration.md` §2）。

---

## 8. 联调问题回传

失败时记录：**HTTP 状态、`error.code`、`request_id`、路径**。不要附带问题正文、技能正文、关键词、链接或 token（与 V3 §5 一致）。

---

## 9. Git 与任务边界（本机约定）

- 功能开发在 `feat/Pxx-Txx-*` 分支；任务范围内改动 + 必要单测。
- **未经明确要求不 commit / push**。
- 不修改 `0_kelin/`、`1_plan/`、`4_server/` 作为 iOS 任务的一部分；服务端能力以 OpenAPI / fixture / 对方交付为准。

---

## 10. 实现 checklist（传艺 / 问艺 API）

- [x] `CraftDTO` / `AskDTO` + 严格解码
- [x] `APIEndpoint` 工厂方法（含 DELETE body）
- [x] `CraftService` / `AskService` + Mock
- [x] `APIErrorMapper`：`ASK_CLOSED`、`MODERATION_REJECTED`
- [x] `client_id` 持久化与重放（`V3ClientIDStore`）
- [x] 传艺 / 问艺主路径：`usesRemoteAPI == true` 时走 Service（Preview / 无网络仍可用 Mock sample）
- [x] 评价 / 追问 / 列表 cursor 与 `INVALID_CURSOR` 处理
- [x] 精灵公开页路由使用 `spirit_id`（UUID）；问艺响应含 `spirit_id` 时详情可点精灵名
- [ ] 联调清单 §7 / §11 全路径**人工**验收（本机 API + 真机，记录 `request_id`）

说明：`GET /ask/helped` 无问艺首页入口；步骤 7 可用抓包或后续单独入口验证，不阻塞 §11 主表 1–6、8–10。

---

## 11. V3-T20 端到端验收表（人工填写）

**环境**：真机 Debug、`AppEnvironment.makeDefault()`（`usesRemoteAPI: true`）；设置 → API 选「本机」；`Debug.xcconfig` 与 ATS 与联调 IP 一致。联调前重启服务端 **api + worker**（见 `ios-integration.md` §2）。

**双账号**：主人 A（传艺 + 收分）、提问者 B（问艺 + 拉公开页）。B 问 A 的精灵，勿问自己（404）。

| 步 | 操作（与 `v3-ios-integration.md` 一致） | iOS 入口 | 通过 | `request_id` / 备注 |
| :---: | :--- | :--- | :---: | :--- |
| 1 | A：`GET /craft/skills` 空列表、总分 0 | 传艺 Tab | ☐ | |
| 2 | A：`POST /craft/skills`；同 `client_id` 重放 id 不变；换内容 409 | 教一项本事 | ☐ | |
| 3 | A：列表、详情、`PATCH` 保存，id 不变 | 技能详情 / 编辑 | ☐ | |
| 4 | A：自测 ticket + turn，回复含服务端文案（stub 时为「自测回复」） | 自测 | ☐ | |
| 5 | B：`POST /ask/questions`，`matched` true，`spirit_name` 为 A | 问艺 → 提问 | ☐ | |
| 6 | B：recent、全部、详情、追问、评价；**再评一次**仍为首次等级 | 问艺列表 / 解答 / 评价 | ☐ | |
| 7 | worker 在跑：A 技能分变化、`GET /craft/redeem`；可选 `GET /ask/helped` | 传艺列表 / 积分兑换 | ☐ | 不在 App 内加 5/10 分 |
| 8 | B：`GET /spirits/{spirit_id}/public`，仅标题 + 职称，无正文 | 问答详情 → 精灵名 | ☐ | 需问艺记录带 `spirit_id` |
| 9 | A：技能改 **private** 后 B 再提问 → `matched` false，`question` null | 技能可见性 + 问艺 | ☐ | |
| 10 | A：删除技能 → 列表空；B 公开页 `skills` 空，`help_count` 仍在 | 删除 + 精灵公开页 | ☐ | |

**Corner cases（期望）**

| 场景 | 期望 | 通过 | 备注 |
| :--- | :--- | :---: | :--- |
| 已评价后追问 | 409 `ASK_CLOSED`，解答页不可再追问 | ☐ | |
| worker 未跑时评价 | 评价成功，主人总分暂不变；刷新列表后仍服务端为准 | ☐ | 不客户端造假分数 |
| stub 模型 | 自测 / 问艺回复为服务端固定句，UI 不硬编码为唯一文案 | ☐ | |
| 换 `view` / 坏 cursor | 全部问答换筛选丢 cursor；`INVALID_CURSOR` 重试 | ☐ | |

**失败回传**（§8）：HTTP 状态、`error.code`、`request_id`、路径 — **不要**附问题正文、技能正文、token。

**构建自检（AI 可执行）**

```bash
cd 3_ios
xcodebuild -project Kelin.xcodeproj -scheme Kelin -configuration Debug \
  -destination 'generic/platform=iOS' \
  -derivedDataPath /tmp/kelin-dd CODE_SIGNING_ALLOWED=NO build
```

单元测试（模拟器，人工）：`KelinTests` 中 `V3T03`–`V3T15`、`V3CraftAskDTOTests`。

---

## 12. V3-T21 清理与发布注意

| 项 | 状态 |
| :--- | :--- |
| App 入口 | `KelinApp` → `AppEnvironment.makeDefault()`，`usesRemoteAPI: true`，真实 `APICraftService` / `APIAskService` |
| Mock / sample | 仅 `#Preview`、`AppEnvironment.preview`、配置加载失败 fallback；传艺详情在远程模式**不再**回退 `CraftBoard.sample` |
| `/api/v1/v3/*` | 工程内无调用 |
| Debug 联调 IP | 仅在 `Debug.xcconfig` + `Debug-Info.plist` ATS；Release 模板见 `Release.xcconfig.example`（占位 HTTPS，无局域网 IP） |
| API 服务器切换 | `showsAPIServerSwitch` 仅 `APP_ENV=dev` 时开启 |

发布前：复制 `Release.xcconfig.example` 为 Release 配置并填入生产 `API_BASE_URL` / Supabase；确认 Info.plist 无开发 IP 例外。
