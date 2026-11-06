import Foundation

extension APIEndpoint {
    // MARK: - 传艺

    static func craftSkills(cursor: String?) -> APIEndpoint {
        pagedGet("/craft/skills", cursor: cursor, extra: [], limit: 20)
    }

    static func craftSkillCreate(body: Data) -> APIEndpoint {
        post("/craft/skills", body: body)
    }

    static func craftSkillDetail(craftID: UUID) -> APIEndpoint {
        get("/craft/skills/\(craftID.uuidString.lowercased())")
    }

    static func craftSkillPatch(craftID: UUID, body: Data) -> APIEndpoint {
        patch("/craft/skills/\(craftID.uuidString.lowercased())", body: body)
    }

    static func craftSkillVisibility(craftID: UUID, body: Data) -> APIEndpoint {
        post("/craft/skills/\(craftID.uuidString.lowercased())/visibility", body: body)
    }

    static func craftSkillDelete(craftID: UUID, body: Data) -> APIEndpoint {
        delete("/craft/skills/\(craftID.uuidString.lowercased())", body: body)
    }

    static func craftSelfTestStart(craftID: UUID) -> APIEndpoint {
        APIEndpoint(
            path: "/craft/skills/\(craftID.uuidString.lowercased())/self-test",
            method: .post,
            body: nil,
            timeout: defaultPOSTTimeout
        )
    }

    static func craftSelfTestTurn(body: Data) -> APIEndpoint {
        post("/craft/self-test/turns", body: body)
    }

    static func craftRedeemStatus() -> APIEndpoint {
        get("/craft/redeem")
    }

    // MARK: - 问艺

    static func askSubmitQuestion(body: Data) -> APIEndpoint {
        post("/ask/questions", body: body)
    }

    static func askRecentQuestions() -> APIEndpoint {
        get("/ask/questions/recent")
    }

    static func askQuestions(view: String, cursor: String?) throws -> APIEndpoint {
        guard V3PublicContract.askQuestionViews.contains(view) else {
            throw AppError.decoding
        }
        return pagedGet(
            "/ask/questions",
            cursor: cursor,
            extra: [URLQueryItem(name: "view", value: view)],
            limit: 20
        )
    }

    static func askQuestionDetail(questionID: UUID) -> APIEndpoint {
        get("/ask/questions/\(questionID.uuidString.lowercased())")
    }

    static func askQuestionTurn(questionID: UUID, body: Data) -> APIEndpoint {
        post("/ask/questions/\(questionID.uuidString.lowercased())/turns", body: body)
    }

    static func askQuestionRating(questionID: UUID, body: Data) -> APIEndpoint {
        post("/ask/questions/\(questionID.uuidString.lowercased())/rating", body: body)
    }

    static func askHelped() -> APIEndpoint {
        get("/ask/helped")
    }

    static func spiritPublicProfile(spiritID: UUID) -> APIEndpoint {
        get("/spirits/\(spiritID.uuidString.lowercased())/public")
    }
}
