import type {
  OnlineLookupMeaningItem,
  OnlineLookupResult,
  SuggestionItem,
} from './curated-vocabulary.service';

export function pickPreferredPhonetic(...candidates: Array<string | undefined>): string {
  const clean = candidates.map((c) => c?.trim() ?? '').filter(Boolean);
  return clean.find((c) => c.startsWith('/') && c.endsWith('/')) ?? clean[0] ?? '';
}

export function groupMeaningsByPos(meanings: OnlineLookupMeaningItem[]): {
  meaningsByPos: Record<string, Array<{ definition: string; example?: string | null }>>;
  availablePos: string[];
} {
  const meaningsByPos: Record<string, Array<{ definition: string; example?: string | null }>> =
    Object.create(null) as Record<string, Array<{ definition: string; example?: string | null }>>;
  const posSet = new Set<string>();
  for (const m of meanings) {
    const pos = m.pos || 'Từ vựng';
    posSet.add(pos);
    if (!meaningsByPos[pos]) {
      meaningsByPos[pos] = [];
    }
    meaningsByPos[pos].push({
      definition: m.definition,
      example: m.example,
    });
  }
  return {
    meaningsByPos,
    availablePos: Array.from(posSet),
  };
}

export function mergeMeaningLists(
  primary: OnlineLookupMeaningItem[],
  secondary: OnlineLookupMeaningItem[],
): OnlineLookupMeaningItem[] {
  const merged: OnlineLookupMeaningItem[] = [];
  const seen = new Set<string>();
  for (const item of [...primary, ...secondary]) {
    const key = `${(item.pos || 'Từ vựng').trim().toLowerCase()}::${item.definition.trim().toLowerCase()}`;
    if (!item.definition.trim() || seen.has(key)) continue;
    seen.add(key);
    merged.push(item);
  }
  return merged.length > 0 ? merged : primary;
}

export function mergeLocalLookupResults(
  curated: OnlineLookupResult | null,
  bundled: OnlineLookupResult | null,
  sqlite: OnlineLookupResult | null,
): OnlineLookupResult | null {
  if (curated) {
    const secondaryMeanings = [
      ...(bundled?.meanings ?? []),
      ...(sqlite?.meanings ?? []),
    ];
    if (secondaryMeanings.length === 0) return curated;
    const combinedMeanings = mergeMeaningLists(curated.meanings, secondaryMeanings);
    const grouped = groupMeaningsByPos(combinedMeanings);
    return {
      ...curated,
      ...(curated.lemma || bundled?.lemma ? { lemma: curated.lemma ?? bundled?.lemma } : {}),
      phonetic: pickPreferredPhonetic(curated.phonetic, sqlite?.phonetic, bundled?.phonetic),
      partOfSpeech: grouped.availablePos[0] || curated.partOfSpeech,
      meanings: combinedMeanings,
      meaningsByPos: grouped.meaningsByPos,
      availablePos: grouped.availablePos,
    };
  }
  if (bundled) {
    if (!sqlite) return bundled;
    const combinedMeanings = mergeMeaningLists(bundled.meanings, sqlite.meanings);
    const grouped = groupMeaningsByPos(combinedMeanings);
    return {
      ...bundled,
      phonetic: pickPreferredPhonetic(bundled.phonetic, sqlite.phonetic),
      partOfSpeech: grouped.availablePos[0] || bundled.partOfSpeech,
      meanings: combinedMeanings,
      meaningsByPos: grouped.meaningsByPos,
      availablePos: grouped.availablePos,
    };
  }
  return sqlite;
}

export function appendUniqueSuggestions(
  collected: SuggestionItem[],
  seen: Set<string>,
  items: SuggestionItem[],
  limit: number,
): void {
  for (const item of items) {
    if (collected.length >= limit) break;
    const key = item.word.trim().toLowerCase();
    if (!key || seen.has(key)) continue;
    seen.add(key);
    collected.push({ word: item.word.trim(), pos: item.pos.trim() });
  }
}
