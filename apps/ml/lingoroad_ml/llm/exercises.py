import json, os

from lingoroad_ml.llm.model_compat import build_completion_params

SYSTEM = "You create English exercises for Vietnamese learners. Return strict JSON."

def build_exercise_messages(skill_code: str, skill_name: str, cefr: str,
                            ex_type: str, count: int) -> list[dict]:
    user = f"""Create {count} exercises. Skill: {skill_name} ({skill_code}).
CEFR level: {cefr} exactly. Type: {ex_type}.
- mcq: 4 options, one correct; distractors = common Vietnamese-learner errors.
- cloze: stem contains '___', options [], correct_answer = missing word/phrase.
- rewrite: stem gives a sentence + instruction; options []; correct_answer = rewritten sentence.
Each item: explanation_vi = short Vietnamese explanation of the answer.
Return JSON: {{"exercises":[{{"stem","options","correct_answer","explanation_vi"}}]}}"""
    return [{"role": "system", "content": SYSTEM}, {"role": "user", "content": user}]

def parse_exercises(raw: str) -> list[dict]:
    clean = raw.strip()
    if clean.startswith("```"):
        clean = clean.split("\n", 1)[-1].rsplit("```", 1)[0].strip()
    try:
        data = json.loads(clean)
    except json.JSONDecodeError as exc:
        raise ValueError(f"LLM returned invalid or truncated JSON response: {exc}") from exc
    items = data.get("exercises", []) if isinstance(data, dict) else []
    valid = []
    for it in items:
        if not it.get("stem") or not it.get("correct_answer"):
            continue
        opts = it.get("options") or []
        if opts and it["correct_answer"] not in opts:
            continue
        valid.append({"stem": it["stem"], "options": opts,
                      "correct_answer": str(it["correct_answer"]),
                      "explanation_vi": it.get("explanation_vi", "")})
    return valid

def generate(client, skill_code, skill_name, cefr, ex_type, count) -> list[dict]:
    model = (
        os.environ.get("AZURE_OPENAI_DEPLOYMENT_NAME")
        or os.environ.get("LINGOROAD_LLM_MODEL_VERSION", "gemini-2.5-flash")
    )
    resp = client.chat.completions.create(
        model=model,
        response_format={"type": "json_object"},
        messages=build_exercise_messages(skill_code, skill_name, cefr, ex_type, count),
        **build_completion_params(model, temperature=0.7),
    )
    return parse_exercises(resp.choices[0].message.content)
