import json
from types import SimpleNamespace

import pytest
from fastapi import HTTPException
from pydantic import ValidationError

from lingoroad_ml.llm import word_lookup
from lingoroad_ml.serving import llm_routes


def _fake_client(payload: dict):
    captured: dict = {}

    class _FakeCompletions:
        def create(self, **kwargs):
            captured.update(kwargs)
            return SimpleNamespace(
                choices=[
                    SimpleNamespace(
                        message=SimpleNamespace(
                            content=json.dumps(payload, ensure_ascii=False)
                        )
                    )
                ]
            )

    client = SimpleNamespace(chat=SimpleNamespace(completions=_FakeCompletions()))
    return client, captured


def test_word_lookup_translates_clause_with_context():
    client, captured = _fake_client(
        {
            "word": "I am a student",
            "lemma": "",
            "phonetic": "",
            "senses": [
                {
                    "pos": "Câu / Mệnh đề",
                    "definition_vi": "Tôi là một học sinh / sinh viên",
                    "example_en": "I am a student at Hanoi University.",
                    "example_vi": "Tôi là sinh viên Đại học Hà Nội.",
                }
            ],
        }
    )

    result = word_lookup.lookup(
        client,
        text="I am a student",
        sentence="I am from Hanoi. I am a student.",
    )

    assert result.word == "I am a student"
    assert result.lemma == ""
    assert len(result.senses) == 1
    assert result.senses[0].pos == "Câu / Mệnh đề"
    assert result.senses[0].definition_vi == "Tôi là một học sinh / sinh viên"
    user_payload = json.loads(captured["messages"][1]["content"])
    assert user_payload["selected_text"] == "I am a student"
    assert user_payload["context_sentence"] == "I am from Hanoi. I am a student."


def test_word_lookup_resolves_phrasal_verb_lemma_and_drops_identical_lemma():
    client, _ = _fake_client(
        {
            "word": "took off",
            "lemma": "take off",
            "phonetic": "/tʊk ɔːf/",
            "senses": [
                {
                    "pos": "Cụm động từ",
                    "definition_vi": "cất cánh (máy bay); cởi bỏ",
                    "example_en": "The plane took off on time.",
                    "example_vi": "Máy bay đã cất cánh đúng giờ.",
                }
            ],
        }
    )

    result = word_lookup.lookup(client, text="took off", sentence="The plane took off.")
    assert result.lemma == "take off"
    assert result.phonetic == "/tʊk ɔːf/"

    same_lemma = word_lookup.parse_lookup_response(
        json.dumps(
            {
                "word": "take off",
                "lemma": "Take Off",
                "senses": [{"pos": "Cụm động từ", "definition_vi": "cất cánh"}],
            }
        ),
        fallback_word="take off",
    )
    assert same_lemma.lemma == ""


def test_word_lookup_rejects_non_english_symbols():
    client, _ = _fake_client({"word": "123", "senses": [{"definition_vi": "123"}]})
    with pytest.raises(ValueError):
        word_lookup.lookup(client, text="12345!!!")


def test_llm_lookup_route_validation_and_502_handling(monkeypatch):
    with pytest.raises(ValidationError):
        llm_routes.WordLookupReq(text="a" * 61)

    monkeypatch.setattr(llm_routes, "_client", lambda: object())

    def _bad_lookup(*args, **kwargs):
        raise ValueError("Lookup response returned no valid definitions")

    monkeypatch.setattr(llm_routes.word_lookup_mod, "lookup", _bad_lookup)

    with pytest.raises(HTTPException) as excinfo:
        llm_routes.llm_lookup(llm_routes.WordLookupReq(text="I am a student"))
    assert excinfo.value.status_code == 502
