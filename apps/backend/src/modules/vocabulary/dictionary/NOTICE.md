# English–Vietnamese dictionary data

The bundled index contains glosses, pronunciations, and bilingual examples from the [Vietnamese Wiktionary contributors](https://vi.wiktionary.org/), extracted by [Wiktextract and Kaikki.org](https://kaikki.org/viwiktionary/rawdata.html). The data in the index is distributed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Each API result from this index includes a link to the entry for attribution.

The source snapshot is the Vietnamese Wiktionary dump dated 2026-10-02, extracted on 2026-11-03. Its compressed raw extract has SHA-256 `1f0abd21982660b5fc2eff5eb3fbacbed2d9fe8f476af794dbed0d927ffb8187`. The index selects English entries, discards duplicate and form-only glosses, and links recorded inflections to their base entries. It keeps bilingual examples framed as sentences and omits audio assets and etymologies.

To rebuild from the [compressed raw extract](https://kaikki.org/viwiktionary/raw-wiktextract-data.jsonl.gz), run from the backend directory.

```text
python scripts/build-en-vi-dictionary.py raw-wiktextract-data.jsonl.gz src/modules/vocabulary/dictionary/en-vi.json.gz
```
