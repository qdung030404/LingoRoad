"""Build the bundled English–Vietnamese index from a viwiktionary Wiktextract dump."""

import argparse
import gzip
import json
import re
import unicodedata
from pathlib import Path


VARIANT_DASHES = str.maketrans({"’": "'", "‘": "'", "ʼ": "'", "ʻ": "'", "‐": "-", "‑": "-"})
SUPPORTED_POS = {
    "adj", "adv", "article", "conj", "contraction", "det", "intj", "noun",
    "num", "particle", "phrase", "prep", "pron", "proverb", "verb",
}
FORM_TAGS = {"form-of", "alt-of"}
FORM_LABEL = re.compile(
    r"^(?:(?:(?:dạng |hình thái )?(?:số nhiều|quá khứ|phân từ|hiện tại)"
    r"|động từ chia ở ngôi)\b.*\bcủa\b"
    r"|(?:cách viết|biến thể|dạng khác)\b.*\bcủa\b)", re.IGNORECASE,
)


def text(value, limit):
    if not isinstance(value, str):
        return ""
    value = " ".join(value.split())
    return value if len(value) <= limit else ""


def word_key(value):
    key = " ".join(unicodedata.normalize("NFKC", value).translate(VARIANT_DASHES).lower().split())
    if not 1 <= len(key) <= 60:
        return ""
    if any(
        ch not in " '-"
        and "LATIN" not in unicodedata.name(ch, "")
        and not unicodedata.category(ch).startswith("M")
        for ch in key
    ):
        return ""
    return key


def example_for(sense):
    for example in sense.get("examples", []):
        english = text(example.get("text"), 220)
        vietnamese = text(example.get("translation"), 220)
        if (
            english and vietnamese and " " in english
            and english[0].isupper() and english[-1] in ".!?"
        ):
            return [english, vietnamese]
    return []


def build(input_path):
    entries = {}
    forms = {}
    with gzip.open(input_path, "rt", encoding="utf-8") as source:
        for line in source:
            row = json.loads(line)
            if row.get("lang_code") != "en" or row.get("pos") not in SUPPORTED_POS:
                continue
            title = text(row.get("word"), 100)
            key = word_key(title)
            if not key:
                continue
            pos = text(row.get("pos_title"), 50) or "Từ vựng"
            for sense in row.get("senses", []):
                for base in sense.get("form_of", []) + sense.get("alt_of", []):
                    if (root := word_key(base.get("word", ""))) and root != key:
                        forms.setdefault(key, set()).add(root)
                if (
                    sense.get("form_of")
                    or sense.get("alt_of")
                    or FORM_TAGS.intersection(sense.get("tags", []))
                ):
                    continue
                glosses = [text(gloss, 380) for gloss in sense.get("glosses", [])]
                gloss = next((gloss for gloss in reversed(glosses) if gloss), "")
                if not gloss or FORM_LABEL.search(gloss):
                    continue
                entry = entries.setdefault(key, {"title": title, "senses": []})
                meanings = entry["senses"]
                if not any(item[:2] == [pos, gloss] for item in meanings):
                    meanings.append([pos, gloss, *example_for(sense)])
            if key not in entries:
                continue
            entry = entries[key]
            if not entry.get("ipa"):
                ipa = next(
                    (value for sound in row.get("sounds", []) if (value := text(sound.get("ipa"), 75))),
                    "",
                )
                if ipa:
                    entry["ipa"] = ipa
            for form in row.get("forms", []):
                if (inflected := word_key(form.get("form", ""))) and inflected != key:
                    forms.setdefault(inflected, set()).add(key)

    for key, entry in entries.items():
        entry["senses"] = entry["senses"][:8]
        if entry["title"] == key:
            del entry["title"]
    aliases = {
        key: roots
        for key, bases in forms.items()
        if key not in entries and (roots := sorted(bases.intersection(entries)))
    }
    return {"entries": entries, "aliases": aliases}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    options = parser.parse_args()
    data = build(options.input)
    if not {"with", "because", "from", "friend"}.issubset(data["entries"]):
        raise ValueError("Missing core English entries in the source extract")
    encoded = json.dumps(data, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode("utf-8")
    options.output.write_bytes(gzip.compress(encoded, mtime=0))
    print(f'{len(data["entries"]):,} entries, {len(data["aliases"]):,} inflected forms')


if __name__ == "__main__":
    main()
