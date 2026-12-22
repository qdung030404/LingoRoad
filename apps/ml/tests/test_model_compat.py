import json
from types import SimpleNamespace
from unittest.mock import MagicMock

import pytest

from lingoroad_ml.llm import advisor, awe, exercises, model_compat, reading_explain, word_lookup
from lingoroad_ml.speech import content, translation


def _recording_client(payload):
    calls: list[dict] = []

    def create(**kwargs):
        calls.append(kwargs)
        raw = payload if isinstance(payload, str) else json.dumps(payload, ensure_ascii=False)
        return SimpleNamespace(
            choices=[SimpleNamespace(message=SimpleNamespace(content=raw))]
        )

    base = SimpleNamespace(chat=SimpleNamespace(completions=SimpleNamespace(create=create)))
    base.with_options = lambda **_: base
    return base, calls


@pytest.mark.parametrize("model_name", ["gpt-5.4-mini", "  GPT-5  ", "o1-mini", "o3-mini", "o4-mini"])
def test_build_completion_params_for_reasoning_models_omits_temperature_and_max_tokens(model_name):
    assert model_compat.is_reasoning_model(model_name) is True
    params = model_compat.build_completion_params(
        model_name,
        max_tokens=480,
        reasoning_max_tokens=2000,
        temperature=0.4,
    )
    assert params == {"max_completion_tokens": 2000}
    assert "temperature" not in params
    assert "max_tokens" not in params

    fallback = model_compat.build_completion_params(
        model_name,
        max_tokens=4096,
        temperature=0,
    )
    assert fallback == {"max_completion_tokens": 4096}
    assert "temperature" not in fallback


@pytest.mark.parametrize("model_name", ["gemini-2.5-flash", "gpt-4o-mini", "gpt-4.1-mini"])
def test_build_completion_params_for_standard_models_preserves_legacy_params(model_name):
    assert model_compat.is_reasoning_model(model_name) is False
    params = model_compat.build_completion_params(
        model_name,
        max_tokens=480,
        reasoning_max_tokens=2000,
        temperature=0.4,
    )
    assert params == {"max_tokens": 480, "temperature": 0.4}


def test_speech_content_omits_temperature_for_gpt5(monkeypatch):
    monkeypatch.setenv("SPEAKING_CONTENT_MODEL", "gpt-5.4-mini")
    transcript = (
        "I live in Hanoi with my family and I enjoy reading books after school "
        "because reading helps me learn new things every single day."
    )

    eval_client, eval_calls = _recording_client(
        {
            "vocabulary": 75,
            "grammar": 80,
            "topic": 85,
            "strengths": ["Rõ ý."],
            "improvements": [],
        }
    )
    monkeypatch.setattr(content, "_client", lambda: eval_client)
    res = content.evaluate("Introduce yourself", [], transcript, 20)
    assert res["status"] == "succeeded"
    assert eval_calls[0]["max_completion_tokens"] == 8192
    assert "temperature" not in eval_calls[0]
    assert "max_tokens" not in eval_calls[0]

    task_client, task_calls = _recording_client({"taskResults": [
        {"id": "task-1", "completed": True, "quote": "Can I have a black coffee, please?", "feedbackVi": "Bạn đã gọi cà phê."}
    ]})
    monkeypatch.setattr(content, "_client", lambda: task_client)
    task_res = content.check_roleplay_tasks(
        "At a cafe",
        [{"id": "task-1", "titleEn": "Order coffee", "criteriaEn": "Order a drink"}],
        [{"role": "USER", "transcript": "Can I have a black coffee, please?"}],
    )
    assert task_res["status"] == "succeeded"
    assert task_calls[0]["max_completion_tokens"] == 2048
    assert "temperature" not in task_calls[0]
    assert "max_tokens" not in task_calls[0]

    rp_client, rp_calls = _recording_client(
        {
            "title": "Đặt phòng khách sạn",
            "text": "Book a hotel room.",
            "tasks": [],
            "vocabulary": [],
            "phrases": [],
        }
    )
    monkeypatch.setattr(content, "_client", lambda: rp_client)
    rp_res = content.generate_custom_roleplay("Đặt phòng khách sạn ở London", cefr_level="B1")
    assert rp_res["cefrLevel"] == "B1"
    assert rp_calls[0]["max_completion_tokens"] == 8192
    assert "temperature" not in rp_calls[0]
    assert "max_tokens" not in rp_calls[0]


def test_speech_translation_omits_temperature_for_gpt5(monkeypatch):
    monkeypatch.setenv("SPEAKING_CONTENT_MODEL", "gpt-5.4-mini")
    client = MagicMock()
    client.with_options.return_value.chat.completions.create.return_value = SimpleNamespace(
        choices=[SimpleNamespace(message=SimpleNamespace(content='{"translationVi":"Xin chào!"}'))]
    )
    monkeypatch.setattr(translation, "_client", lambda: client)

    out = translation.translate("Hello!")
    assert out["translationVi"] == "Xin chào!"
    kwargs = client.with_options.return_value.chat.completions.create.call_args.kwargs
    assert kwargs["max_completion_tokens"] == 4096
    assert "temperature" not in kwargs
    assert "max_tokens" not in kwargs


def test_awe_and_other_llm_modules_omit_temperature_for_gpt5(monkeypatch):
    monkeypatch.setenv("AZURE_OPENAI_DEPLOYMENT_NAME", "gpt-5.4-mini")

    awe_client, awe_calls = _recording_client({"feedback": [], "overall_vi": "Tốt"})
    awe.evaluate(awe_client, "Write about books", "I love reading books every day.")
    assert "temperature" not in awe_calls[0]

    cefr_client, cefr_calls = _recording_client(
        {
            "level_evaluation": {
                "on_topic": True,
                "status": "MEETS_EXPECTATIONS",
                "summary_vi": "Đạt yêu cầu.",
                "encouragement_vi": "Tốt lắm!",
            },
            "grammar_checklist": [],
            "improvement_steps": ["Tiếp tục luyện viết."],
            "feedback": [],
        }
    )
    awe.evaluate_cefr(cefr_client, "Write a note", "I went to the library yesterday.", target_cefr="A2")
    assert "temperature" not in cefr_calls[0]

    adv_client, adv_calls = _recording_client("Bạn nên ôn tập thêm thì quá khứ đơn.")
    advisor.answer("Nên học gì tiếp?", [], lambda _: [], adv_client)
    assert "temperature" not in adv_calls[0]

    exp_client, exp_calls = _recording_client("Đáp án đúng vì đoạn văn nêu rõ thông tin này.")
    reading_explain.explain(
        exp_client,
        passage="Trees cool the street.",
        question_prompt="What cools the street?",
        question_type="MULTIPLE_CHOICE",
        options=["Trees", "Cars"],
        selected_option="Cars",
        correct_option="Trees",
    )
    assert "temperature" not in exp_calls[0]

    ex_client, ex_calls = _recording_client({"exercises": []})
    exercises.generate(ex_client, "grammar.past", "Past Simple", "A2", "mcq", 1)
    assert "temperature" not in ex_calls[0]

    lk_client, lk_calls = _recording_client(
        {
            "word": "resilient",
            "senses": [{"pos": "Tính từ", "definition_vi": "kiên cường"}],
        }
    )
    word_lookup.lookup(lk_client, "resilient")
    assert lk_calls[0]["max_completion_tokens"] == 600
    assert "temperature" not in lk_calls[0]
    assert "max_tokens" not in lk_calls[0]
