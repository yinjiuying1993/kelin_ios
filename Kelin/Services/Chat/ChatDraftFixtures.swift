import Foundation

enum ChatDraftFixtures {
    // Handoff chat turn. Not locked to the fetched OpenAPI bytes or the older P16 SHA.

    static let ordinarySuccessEnvelope = """
    {
      "ok": true,
      "data": {
        "resource": {
          "type": "chat_turn",
          "generation_source": "stub",
          "user_message": {
            "id": "10000000-0000-4000-8000-000000000001",
            "content": "亮着。今天还下雨了。"
          },
          "spirit_message": {
            "id": "10000000-0000-4000-8000-000000000002",
            "content": "雨下得大的时候，屋檐下会很安静。"
          },
          "conversation_window_id": "40000000-0000-4000-8000-000000000001",
          "should_extract": false,
          "usage": { "input_units": 12, "output_units": 8 },
          "speech_audio": null
        },
        "patch": {
          "snapshot_version": 8,
          "spirit": null,
          "room": null
        }
      },
      "error": null,
      "request_id": "fixture-chat-ordinary",
      "server_time": "2026-09-10T08:00:02Z"
    }
    """

    static let voiceSuccessEnvelope = """
    {
      "ok": true,
      "data": {
        "resource": {
          "type": "chat_turn",
          "generation_source": "provider",
          "user_message": {
            "id": "10000000-0000-4000-8000-000000000001",
            "content": "亮着。今天还下雨了。"
          },
          "spirit_message": {
            "id": "10000000-0000-4000-8000-000000000002",
            "content": "雨下得大的时候，屋檐下会很安静。"
          },
          "conversation_window_id": "40000000-0000-4000-8000-000000000001",
          "should_extract": false,
          "usage": { "input_units": 12, "output_units": 8 },
          "speech_audio": {
            "type": "speech_audio",
            "audio_url": "https://kelin.invalid/object/kelin-tts/tts/00000000-0000-4000-8000-0000000000a1/10000000-0000-4000-8000-000000000002/default.m4a?exp=1780000000&sig=abc",
            "mime": "audio/mp4",
            "duration_ms": 1820,
            "expires_at": "2026-09-14T12:10:00Z",
            "cache_hit": false
          }
        },
        "patch": {
          "snapshot_version": 8,
          "spirit": null,
          "room": null
        },
        "quotas": [
          {
            "capability": "chat",
            "used": 1,
            "limit": 100,
            "reset_at": "2026-09-12T16:00:00Z"
          },
          {
            "capability": "tts",
            "used": 1,
            "limit": 20,
            "reset_at": "2026-09-12T16:00:00Z"
          }
        ]
      },
      "error": null,
      "request_id": "fixture-chat-voice",
      "server_time": "2026-09-10T08:00:02Z"
    }
    """
}
