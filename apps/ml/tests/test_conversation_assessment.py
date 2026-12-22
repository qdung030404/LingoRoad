import io
import json
import struct
import wave
from types import SimpleNamespace
import pytest
from fastapi.testclient import TestClient
from lingoroad_ml.serving.app import app
from lingoroad_ml.speech import azure, content, topic


@pytest.fixture(autouse=True)
def no_internal_auth(monkeypatch):
    monkeypatch.delenv("LINGOROAD_ML_INTERNAL_TOKEN", raising=False)


def test_conversation_content_uses_only_learner_evidence(monkeypatch):
    calls = []
    result = {"vocabulary": 71.5, "grammar": 80.5, "topic": 90.5,
              "strengths": ["Rõ ý"], "improvements": []}
    def create(**kwargs):
        calls.append(kwargs)
        return SimpleNamespace(choices=[SimpleNamespace(message=SimpleNamespace(content=json.dumps(result)))])
    client = SimpleNamespace(chat=SimpleNamespace(completions=SimpleNamespace(create=create)))
    monkeypatch.setattr(content, "_client", lambda: SimpleNamespace(with_options=lambda **kwargs: client))
    monkeypatch.setenv("SPEAKING_CONTENT_MODEL", "fixture")
    turns = [{"role": "ASSISTANT", "transcript": "Please describe your hobbies."},
             {"role": "USER", "transcript": "I enjoy reading books and playing chess with my friends because these activities help me learn and relax after school every day."}]
    with TestClient(app) as api:
        response = api.post("/speech/conversation/content", json={"topic": "Hobbies", "turns": turns})
        assert response.status_code == 200
        assert response.json()["overall"] == pytest.approx(80.83333333333333)
        assert response.json()["rubricVersion"] == "conversation-content-v1"
        sent = json.loads(calls[0]["messages"][1]["content"])
        assert sent["transcript"] == turns[1]["transcript"]
        assert sent["conversation"] == turns
        result["improvements"] = [{"quote": turns[0]["transcript"], "explanationVi": "x", "suggestion": "x"}]
        assert api.post("/speech/conversation/content", json={"topic": "Hobbies", "turns": turns}).json()["improvements"] == []


def test_assistant_words_do_not_meet_minimum_learner_words(monkeypatch):
    monkeypatch.setattr(content, "_client", lambda: pytest.fail("provider must not be called"))
    with TestClient(app) as api:
        response = api.post("/speech/conversation/content", json={"topic": "Family", "turns": [
            {"role": "ASSISTANT", "transcript": "many words " * 30}, {"role": "USER", "transcript": ""}]})
        assert response.json()["status"] == "insufficient_data"


def test_pronunciation_endpoint_preserves_audio_and_uses_conversation_limits(monkeypatch):
    calls = []
    def assess(data, **kwargs):
        calls.append((data, kwargs))
        return {"accuracy": 32.5, "fluency": 58.4, "prosody": None, "overall": None}
    monkeypatch.setattr(topic, "assess", assess)
    with TestClient(app) as api:
        result = api.post("/speech/conversation/score", content=b"wav-fixture").json()
    assert calls[0][0] == b"wav-fixture"
    assert calls[0][1]["max_seconds"] == 180
    assert result["assessmentProfile"] == "conversation-speaking-v1"
    assert result["accuracy"] == 32.5
    assert result["prosody"] is None


def test_conversation_wav_limit_does_not_change_short_recording_contract():
    data = io.BytesIO()
    with wave.open(data, "wb") as audio:
        audio.setparams((1, 2, 16000, 0, "NONE", "not compressed"))
        audio.writeframes(struct.pack("<h", 1000) * (70 * 16000))
    assert azure.validate_audio(data.getvalue(), max_seconds=180, max_bytes=6 * 1024 * 1024) == 70
    with pytest.raises(Exception) as failure:
        azure.validate_audio(data.getvalue())
    assert failure.value.status_code == 413


def test_empty_provider_turn_does_not_reject_whole_conversation(monkeypatch):
    seen = []
    def evaluate(topic, hints, transcript, duration, *, conversation):
        seen.extend(conversation)
        return {"status": "succeeded", "overall": 67.5}
    monkeypatch.setattr(content, "evaluate", evaluate)
    with TestClient(app) as api:
        response = api.post("/speech/conversation/content", json={"topic": "Family", "perTurn": True,
            "turns": [{"role": "USER", "itemId": "empty", "transcript": ""},
                      {"role": "USER", "itemId": "answer", "transcript": "My name is Anna."}]})
    assert response.status_code == 200
    assert response.json()["assessmentScope"] == "whole_conversation"
    assert len(seen) == 1
    assert seen[0]["itemId"] == "answer"


def test_roleplay_task_check_filters_unknown_ids_and_requires_user_speech(monkeypatch):
    payload = {"taskResults": [
        {"id": "task-2", "completed": True, "quote": "I am from Da Nang.", "feedbackVi": "Bạn đã nói về quê hương."},
        {"id": "unknown-task", "completed": True, "quote": "Hi there!", "feedbackVi": "Không hợp lệ."},
        {"id": "task-1", "completed": True, "quote": "Where are you from?", "feedbackVi": "Bạn đã đặt câu hỏi."},
    ]}

    def create(**kwargs):
        return SimpleNamespace(
            choices=[SimpleNamespace(message=SimpleNamespace(content=json.dumps(payload)))]
        )

    client = SimpleNamespace(chat=SimpleNamespace(completions=SimpleNamespace(create=create)))
    monkeypatch.setattr(content, "_client", lambda: SimpleNamespace(with_options=lambda **kwargs: client))
    monkeypatch.setenv("SPEAKING_CONTENT_MODEL", "fixture")
    tasks = [
        {"id": "task-1", "titleVi": "Hỏi bạn mới một câu hỏi", "titleEn": "Ask a question", "criteriaEn": "Learner asks the new friend a question."},
        {"id": "task-2", "titleVi": "Nói về quê hương", "titleEn": "Chat about hometown", "criteriaEn": "Learner mentions their hometown."},
    ]
    with TestClient(app) as api:
        empty_res = api.post(
            "/speech/roleplay/check-tasks",
            json={"situation": "Birthday party", "tasks": tasks, "turns": [{"role": "ASSISTANT", "transcript": "Hi there!"}]},
        )
        assert empty_res.status_code == 200
        assert empty_res.json()["completedTaskIds"] == []

        ok_res = api.post(
            "/speech/roleplay/check-tasks",
            json={
                "situation": "Birthday party",
                "tasks": tasks,
                "turns": [
                    {"role": "ASSISTANT", "transcript": "Hi there!"},
                    {"role": "USER", "transcript": "Where are you from? I am from Da Nang."},
                ],
            },
        )
        assert ok_res.status_code == 200
        assert ok_res.json()["completedTaskIds"] == ["task-1", "task-2"]


def test_roleplay_content_assessment_grounds_task_quotes(monkeypatch):
    llm_out = {
        "vocabulary": 78.0,
        "grammar": 82.0,
        "topic": 86.0,
        "strengths": ["Giao tiếp tự nhiên đúng vai"],
        "improvements": [],
        "taskResults": [
            {"id": "task-1", "completed": True, "quote": "Where do you work?", "feedbackVi": "Bạn đã chủ động đặt câu hỏi làm quen."},
            {"id": "task-2", "completed": True, "quote": "Hallucinated sentence not in transcript", "feedbackVi": "Đã nói về quê hương."},
        ],
    }

    def create(**kwargs):
        return SimpleNamespace(
            choices=[SimpleNamespace(message=SimpleNamespace(content=json.dumps(llm_out)))]
        )

    client = SimpleNamespace(chat=SimpleNamespace(completions=SimpleNamespace(create=create)))
    monkeypatch.setattr(content, "_client", lambda: SimpleNamespace(with_options=lambda **kwargs: client))
    monkeypatch.setenv("SPEAKING_CONTENT_MODEL", "fixture")
    roleplay = {
        "situationVi": "Tiệc sinh nhật của Amy",
        "aiPersona": "Alex, Amy's friend",
        "learnerRole": "Guest at Amy's birthday party",
        "tasks": [
            {"id": "task-1", "titleVi": "Hỏi một câu hỏi", "titleEn": "Ask a question", "criteriaEn": "Ask a question"},
            {"id": "task-2", "titleVi": "Nói về quê hương", "titleEn": "Chat about hometown", "criteriaEn": "Mention hometown"},
            {"id": "task-3", "titleVi": "Đề xuất hoạt động", "titleEn": "Suggest an activity", "criteriaEn": "Suggest activity"},
        ],
    }
    turns = [
        {"role": "ASSISTANT", "transcript": "Hi! Nice to meet you at Amy's party."},
        {"role": "USER", "transcript": "Nice to meet you too! Where do you work? I grew up in Hanoi."},
    ]
    with TestClient(app) as api:
        res = api.post(
            "/speech/conversation/content",
            json={"topic": "Gặp một người bạn mới", "turns": turns, "roleplay": roleplay},
        )
        assert res.status_code == 200
        body = res.json()
        assert body["rubricVersion"] == "roleplay-content-v1"
        assert len(body["taskResults"]) == 3
        assert body["taskResults"][0]["completed"] is True
        assert body["taskResults"][0]["quote"] == "Where do you work?"
        assert body["taskResults"][1]["completed"] is False
        assert body["taskResults"][1]["quote"] is None
        assert body["taskResults"][2]["completed"] is False


def test_roleplay_live_does_not_credit_assistant_or_missing_evidence(monkeypatch):
    payload = {"taskResults": [
        {"id": "task-1", "completed": True, "quote": "How do you know Amy?", "feedbackVi": "Đã hỏi."},
        {"id": "task-2", "completed": True, "quote": "San Francisco", "feedbackVi": "Đã kể quê hương."},
        {"id": "task-3", "completed": True, "quote": None, "feedbackVi": "Đã đề xuất."},
    ]}
    def create(**kwargs):
        return SimpleNamespace(choices=[SimpleNamespace(message=SimpleNamespace(content=json.dumps(payload)))])
    client = SimpleNamespace(chat=SimpleNamespace(completions=SimpleNamespace(create=create)))
    monkeypatch.setattr(content, "_client", lambda: SimpleNamespace(with_options=lambda **kwargs: client))
    monkeypatch.setenv("SPEAKING_CONTENT_MODEL", "fixture")
    tasks = [
        {"id": "task-1", "titleEn": "Ask a question", "criteriaEn": "Learner asks a question."},
        {"id": "task-2", "titleEn": "Chat about hometown", "criteriaEn": "Learner mentions their own hometown."},
        {"id": "task-3", "titleEn": "Suggest an activity", "criteriaEn": "Learner recommends an activity."},
    ]
    result = content.check_roleplay_tasks("Meet Maya", tasks, [
        {"role": "ASSISTANT", "transcript": "I'm from San Francisco. How do you know Amy?"},
        {"role": "USER", "transcript": "Amy is my friend."},
    ])
    assert result["status"] == "succeeded"
    assert result["completedTaskIds"] == []
    assert all(not item["completed"] for item in result["taskResults"])


def test_roleplay_content_tolerates_extra_llm_fields_and_fences(monkeypatch):
    llm_raw = """```json
    {
      "rubricVersion": "roleplay-content-v1",
      "overall": 75,
      "vocabulary": 70,
      "grammar": 75,
      "topic": 80,
      "strengths": ["Ý 1", "Ý 2", "Ý 3", "Ý 4 dư"],
      "improvements": [
        {"quote": "I took out.", "explanationVi": "Dùng to go.", "suggestion": "To go, please.", "extra": "ignored"},
        {"quote": "", "explanationVi": "Bỏ qua câu rỗng", "suggestion": "Skip."}
      ],
      "taskResults": [
        {"id": "task-1", "titleVi": "Gọi món", "completed": true, "quote": "I took out.", "feedbackVi": ""}
      ]
    }
    ```"""

    def create(**kwargs):
        return SimpleNamespace(
            choices=[SimpleNamespace(message=SimpleNamespace(content=llm_raw))]
        )

    client = SimpleNamespace(chat=SimpleNamespace(completions=SimpleNamespace(create=create)))
    monkeypatch.setattr(content, "_client", lambda: SimpleNamespace(with_options=lambda **kwargs: client))
    monkeypatch.setenv("SPEAKING_CONTENT_MODEL", "gemini-2.5-flash")
    roleplay = {
        "situationVi": "Tại quán burger",
        "aiPersona": "Leo",
        "learnerRole": "Customer",
        "tasks": [{"id": "task-1", "titleVi": "Gọi món", "titleEn": "Order", "criteriaEn": "Order food"}],
    }
    turns = [{"role": "USER", "transcript": "I took out."}]
    with TestClient(app) as api:
        res = api.post(
            "/speech/conversation/content",
            json={"topic": "Burger shop", "turns": turns, "roleplay": roleplay},
        )
        assert res.status_code == 200
        body = res.json()
        assert body["status"] == "succeeded"
        assert body["overall"] == pytest.approx(75.0)
        assert len(body["strengths"]) == 3
        assert len(body["improvements"]) == 1
        assert body["taskResults"][0]["completed"] is True
        assert body["taskResults"][0]["feedbackVi"] == "Đã hoàn thành nhiệm vụ."


def test_custom_roleplay_generation_normalizes_tasks_and_icon(monkeypatch):
    generated = {
        "title": "Phỏng vấn Frontend Developer",
        "text": "Interview for a Frontend Developer position at a global tech startup.",
        "situationVi": "Bạn đang tham gia buổi phỏng vấn trực tuyến cho vị trí Frontend Developer.",
        "goalVi": "Giới thiệu kinh nghiệm và đặt câu hỏi về đội ngũ kỹ thuật",
        "goalEn": "Highlight your frontend experience and ask about the engineering team",
        "learnerRole": "A Frontend Developer candidate interviewing at a tech startup.",
        "aiPersona": "Sarah, an Engineering Manager interviewing frontend candidates.",
        "openingInstruction": "Welcome the candidate to the interview and ask them to introduce their recent projects.",
        "iconKey": "interview",
        "tasks": [
            {"id": "custom-1", "titleVi": "Nêu kinh nghiệm dự án thực tế", "titleEn": "Share project experience", "criteriaEn": "Candidate describes a frontend project."},
            {"id": "custom-2", "titleVi": "Giải thích cách tối ưu hiệu năng", "titleEn": "Explain performance optimization", "criteriaEn": "Candidate explains how they optimize UI performance."},
        ],
        "vocabulary": [{"word": "scalability", "meaningVi": "khả năng mở rộng", "example": "We focus on scalability."}],
        "phrases": [{"text": "In my previous project, I built reusable components.", "meaningVi": "Ở dự án trước, tôi đã xây dựng các component tái sử dụng."}],
    }

    def create(**kwargs):
        return SimpleNamespace(
            choices=[SimpleNamespace(message=SimpleNamespace(content=json.dumps(generated)))]
        )

    client = SimpleNamespace(chat=SimpleNamespace(completions=SimpleNamespace(create=create)))
    monkeypatch.setattr(content, "_client", lambda: SimpleNamespace(with_options=lambda **kwargs: client))
    monkeypatch.setenv("SPEAKING_CONTENT_MODEL", "gemini-2.5-flash")
    with TestClient(app) as api:
        res = api.post(
            "/speech/roleplay/generate",
            json={
                "prompt": "Phỏng vấn Frontend Developer ở công ty nước ngoài",
                "cefrLevel": "C1",
            },
        )
        assert res.status_code == 200
        body = res.json()
        assert body["cefrLevel"] == "C1"
        assert body["iconKey"] == "interview"
        assert len(body["tasks"]) == 3
        assert [t["id"] for t in body["tasks"]] == ["task-1", "task-2", "task-3"]
        assert len(body["vocabulary"]) == 1
        assert len(body["phrases"]) == 1



