import Foundation


enum V1ContractLock {
    /// SHA-256 of `GET http://192.168.100.212:8000/openapi.json` on 2026-10-12.
    static let fetchedOpenAPISHA256 = "4dabb779f4ba0c63a824112f1e86384a8c98036dffd4b11db9181c2566503068"
    /// Digest printed in `1_plan/phases/ios-handoff.md`. It does not match the fetched bytes.
    static let handoffDocumentSHA256 = "d688d428886a79e3f1d6b50a2ccf332191643ba497863412e7f2a7c35d6d0c7e"
    /// P16 live OpenAPI. Historical only; current fixtures must not use it as the lock.
    static let v0OpenAPISHA256 = "614c0fd78437ce625aa5f184088736b27388369aba40835bf8326b92cc18fb70"
}

enum BootstrapDraftFixtures {
    // Fields follow the fetched OpenAPI `BootstrapSnapshot` / `SpiritPublic` / `RoomPublic`.
    // There is no onboarding object and no five-round hatching snapshot.

    static let newUserEnvelope = """
    {
      "ok": true,
      "data": {
        "schema_version": 2,
        "snapshot_version": 0,
        "api_version": "v1",
        "spirit": null,
        "room": null,
        "latest_memories": [],
        "unread_postcards": [],
        "active_pact": null,
        "report": {
          "status": "locked",
          "report_id": null,
          "eligibility": {
            "is_eligible": false,
            "eligible_at": "2026-09-14T00:00:00Z",
            "days_remaining": 7,
            "required_dialogue_rounds": 10,
            "completed_dialogue_rounds": 0,
            "dialogue_rounds_remaining": 10
          },
          "card": null
        },
        "quotas": [],
        "feature_flags": {
          "remote_search": true
        }
      },
      "error": null,
      "request_id": "req-bootstrap-new-user",
      "server_time": "2026-09-07T03:46:00Z"
    }
    """

    /// Just-created spirit. The old name remains so existing mocks keep compiling.
    static let onboardingUserEnvelope = """
    {
      "ok": true,
      "data": {
        "schema_version": 2,
        "snapshot_version": 12,
        "api_version": "v1",
        "spirit": {
          "id": "00000000-0000-0000-0000-000000000101",
          "name": "未名",
          "egg": "warm",
          "invite_code": "ABCD2345",
          "closeness": 65,
          "curiosity": 55,
          "sharpness": 35,
          "nocturnal": 40,
          "stubborn": 40,
          "hunger": 80,
          "energy": 80,
          "mood": 60,
          "bond": 0,
          "stage": "whelp",
          "status": "home",
          "version": 1,
          "hatched_at": "2026-09-07T03:46:00Z",
          "created_at": "2026-09-07T03:46:00Z"
        },
        "room": {
          "stage_image_key": "whelp_image",
          "primary_emotion_label": "平静",
          "letter_key": null,
          "text_status": "在家",
          "status": "home"
        },
        "latest_memories": [],
        "unread_postcards": [],
        "active_pact": null,
        "report": {
          "status": "locked",
          "report_id": null,
          "eligibility": {
            "is_eligible": false,
            "eligible_at": "2026-09-14T00:00:00Z",
            "days_remaining": 4,
            "required_dialogue_rounds": 10,
            "completed_dialogue_rounds": 3,
            "dialogue_rounds_remaining": 7
          },
          "card": null
        },
        "quotas": [
          {"capability": "chat", "used": 2, "limit": 100, "reset_at": "2026-09-08T00:00:00Z"}
        ],
        "feature_flags": {
          "remote_search": true
        }
      },
      "error": null,
      "request_id": "req-bootstrap-created-room",
      "server_time": "2026-09-07T03:46:00Z"
    }
    """

    static var createdRoomEnvelope: String { onboardingUserEnvelope }

    static let fullUserEnvelope = """
    {
      "ok": true,
      "data": {
        "schema_version": 2,
        "snapshot_version": 184,
        "api_version": "v1",
        "spirit": {
          "id": "00000000-0000-0000-0000-000000000201",
          "name": "雾生",
          "egg": "cold",
          "invite_code": "WXYZ6789",
          "closeness": 35,
          "curiosity": 45,
          "sharpness": 70,
          "nocturnal": 60,
          "stubborn": 55,
          "hunger": 72,
          "energy": 68,
          "mood": 55,
          "bond": 12,
          "stage": "formed",
          "status": "home",
          "version": 184,
          "hatched_at": "2026-09-01T03:46:00Z",
          "created_at": "2026-08-30T03:46:00Z"
        },
        "room": {
          "stage_image_key": "formed_image",
          "primary_emotion_label": "专注",
          "letter_key": null,
          "text_status": "在家",
          "status": "home"
        },
        "latest_memories": [
          {
            "id": "50000000-0000-4000-8000-000000000001",
            "type": "preference",
            "summary": "希望被叫阿年",
            "tags": ["name"],
            "salience": 80,
            "confidence": 0.9,
            "status": "active",
            "version": 1,
            "created_at": "2026-09-02T03:46:00Z"
          }
        ],
        "unread_postcards": [],
        "active_pact": null,
        "report": {
          "status": "locked",
          "report_id": null,
          "eligibility": {
            "is_eligible": false,
            "eligible_at": "2026-09-14T00:00:00Z",
            "days_remaining": 4,
            "required_dialogue_rounds": 10,
            "completed_dialogue_rounds": 3,
            "dialogue_rounds_remaining": 7
          },
          "card": null
        },
        "quotas": [
          {"capability": "chat", "used": 12, "limit": 100, "reset_at": "2026-09-08T00:00:00Z"},
          {"capability": "tts", "used": 1, "limit": 20, "reset_at": "2026-09-08T00:00:00Z"}
        ],
        "feature_flags": {
          "remote_search": true
        }
      },
      "error": null,
      "request_id": "req-bootstrap-full-user",
      "server_time": "2026-09-07T03:46:00Z"
    }
    """

    static let missingRequiredFieldEnvelope = """
    {
      "ok": true,
      "data": {
        "schema_version": 2,
        "snapshot_version": 1,
        "api_version": "v1",
        "spirit": null,
        "room": null,
        "latest_memories": [],
        "unread_postcards": [],
        "active_pact": null,
        "report": {
          "status": "locked",
          "report_id": null,
          "eligibility": {
            "is_eligible": false,
            "eligible_at": "2026-09-14T00:00:00Z",
            "days_remaining": 7,
            "required_dialogue_rounds": 10,
            "completed_dialogue_rounds": 0,
            "dialogue_rounds_remaining": 10
          },
          "card": null
        },
        "quotas": [],
        "feature_flags": {
          "remote_search": true
        }
      },
      "error": null,
      "request_id": "req-bootstrap-missing-onboarding",
      "server_time": "2026-09-07T03:46:00Z"
    }
    """

    /// Live OpenAPI `SpiritPublic` + `RoomPublic` (SHA fc79081f…): no user_id /
    /// last_interact_at / updated_at; layers are strings; timestamps may be
    /// microseconds with +00:00.
    static let liveSpiritPublicEnvelope = """
    {
      "ok": true,
      "data": {
        "schema_version": 2,
        "snapshot_version": 1,
        "api_version": "v1",
        "spirit": {
          "id": "00000000-0000-0000-0000-000000000101",
          "name": "未名",
          "egg": "warm",
          "invite_code": "ABCD2345",
          "closeness": 65,
          "curiosity": 55,
          "sharpness": 35,
          "nocturnal": 40,
          "stubborn": 40,
          "hunger": 80,
          "energy": 80,
          "mood": 60,
          "bond": 0,
          "stage": "whelp",
          "status": "home",
          "version": 1,
          "hatched_at": "2026-09-09T10:27:00.123456+00:00",
          "created_at": "2026-09-09T10:27:00.123456+00:00"
        },
        "room": {
          "stage_image_key": "whelp_image",
          "primary_emotion_label": "平静",
          "letter_key": null,
          "text_status": "在家",
          "status": "home"
        },
        "latest_memories": [],
        "unread_postcards": [],
        "active_pact": null,
        "report": {
          "status": "locked",
          "report_id": null,
          "eligibility": {
            "is_eligible": false,
            "eligible_at": "2026-09-16T00:00:00.123456+00:00",
            "days_remaining": 7,
            "required_dialogue_rounds": 10,
            "completed_dialogue_rounds": 0,
            "dialogue_rounds_remaining": 10
          },
          "card": null
        },
        "quotas": [],
        "feature_flags": {
          "remote_search": true
        }
      },
      "error": null,
      "request_id": "req-bootstrap-live-spirit-public",
      "server_time": "2026-09-09T10:27:00.123456+00:00"
    }
    """

    /// Live server RoomPublic / SpiritPublic: no onboarding, no image_feed,
    /// no scholar_marks, no weather.
    static let currentRoomPublicEnvelope = """
    {
      "ok": true,
      "data": {
        "schema_version": 2,
        "snapshot_version": 4,
        "api_version": "v1",
        "spirit": {
          "id": "00000000-0000-0000-0000-000000000101",
          "name": "未名",
          "egg": "warm",
          "invite_code": "ABCD2345",
          "closeness": 65,
          "curiosity": 55,
          "sharpness": 35,
          "nocturnal": 40,
          "stubborn": 40,
          "hunger": 80,
          "energy": 80,
          "mood": 60,
          "bond": 0,
          "stage": "whelp",
          "status": "home",
          "version": 4,
          "hatched_at": "2026-10-12T03:00:00Z",
          "created_at": "2026-10-12T03:00:00Z"
        },
        "room": {
          "stage_image_key": "whelp_image",
          "primary_emotion_label": "平静",
          "letter_key": "lost_recall",
          "text_status": "home",
          "status": "home"
        },
        "latest_memories": [],
        "unread_postcards": [],
        "active_pact": null,
        "report": {
          "status": "locked",
          "report_id": null,
          "eligibility": {
            "is_eligible": false,
            "eligible_at": "2026-10-19T00:00:00Z",
            "days_remaining": 7,
            "required_dialogue_rounds": 10,
            "completed_dialogue_rounds": 0,
            "dialogue_rounds_remaining": 10
          },
          "card": null
        },
        "quotas": [],
        "feature_flags": {
          "remote_search": true
        }
      },
      "error": null,
      "request_id": "req-bootstrap-current-room",
      "server_time": "2026-10-12T03:54:00Z"
    }
    """
}
