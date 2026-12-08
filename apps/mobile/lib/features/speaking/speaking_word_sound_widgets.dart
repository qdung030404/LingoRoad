part of 'speaking_word_sound_sheet.dart';

class _ConversationWordSounds extends StatelessWidget {
  const _ConversationWordSounds({
    required this.word,
    required this.syllables,
    required this.phonemes,
    required this.issues,
    required this.isIpa,
  });

  final Json word;
  final List<Json> syllables;
  final List<Json> phonemes;
  final Set<String> issues;
  final bool isIpa;

  @override
  Widget build(BuildContext context) {
    final sounds = groupWordPhonemes(syllables, phonemes);
    final timing = spokenTiming(word);
    final prosody = word['prosody'];
    final prosodyIssues = issues.intersection({
      'UnexpectedBreak',
      'MissingBreak',
      'Monotone',
    });
    final hasProsody =
        prosody is Map && prosody.values.any((value) => value != null);
    final showProsody =
        timing != null || hasProsody || prosodyIssues.isNotEmpty;
    final prosodyText = prosodyIssues.isNotEmpty
        ? prosodyIssues.map((issue) => speakingIssueLabels[issue]).join(' · ')
        : hasProsody
        ? 'Chưa ghi nhận lỗi ngữ điệu'
        : 'Chưa có dữ liệu ngữ điệu';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (syllables.isNotEmpty || phonemes.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'Âm tiết & âm vị',
            style: designText(18, weight: FontWeight.w500),
          ),
          const SizedBox(height: 12),
          for (final (index, syllable) in syllables.indexed) ...[
            _WordSoundBar(unit: syllable, isIpa: isIpa, syllable: true),
            if (sounds.groups[index].isNotEmpty)
              Container(
                margin: const EdgeInsets.only(left: 14, bottom: 4),
                padding: const EdgeInsets.only(left: 16),
                decoration: const BoxDecoration(
                  border: Border(left: BorderSide(color: AppColors.grey200)),
                ),
                child: Column(
                  children: [
                    for (final phoneme in sounds.groups[index])
                      _WordSoundBar(unit: phoneme, isIpa: isIpa),
                  ],
                ),
              ),
          ],
          if (sounds.unassigned.isNotEmpty) ...[
            if (syllables.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Âm vị',
                  style: designText(14, color: AppColors.grey800),
                ),
              ),
            for (final phoneme in sounds.unassigned)
              _WordSoundBar(unit: phoneme, isIpa: isIpa),
          ],
        ],
        if (showProsody) ...[
          const SizedBox(height: 20),
          Text('Ngữ điệu', style: designText(18, weight: FontWeight.w500)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.grey50,
              borderRadius: AppRadius.cardRadius,
            ),
            child: Row(
              spacing: 8,
              children: [
                const Icon(
                  Icons.timer_outlined,
                  size: 32,
                  color: AppColors.primary600,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        prosodyText,
                        style: designText(16, weight: FontWeight.w500),
                      ),
                      if (timing != null)
                        Text(
                          '${(timing.start / 1000).toStringAsFixed(2)} – ${(timing.end / 1000).toStringAsFixed(2)} giây',
                          style: designText(14, color: AppColors.grey800),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _WordSoundBar extends StatelessWidget {
  const _WordSoundBar({
    required this.unit,
    required this.isIpa,
    this.syllable = false,
  });
  final Json unit;
  final bool isIpa;
  final bool syllable;

  @override
  Widget build(BuildContext context) {
    final symbol = unit[syllable ? 'syllable' : 'phoneme']?.toString() ?? '';
    final label = symbol.isEmpty
        ? '—'
        : isIpa
        ? '/$symbol/'
        : symbol;
    final score = assessmentScore(unit['accuracy']);
    final barColor = score == null
        ? AppColors.grey300
        : score >= 80
        ? AppColors.primary600
        : score >= 60
        ? const Color(0xFFCA8A04)
        : scoreColor(score);
    final scoreColorForText = score == null
        ? AppColors.grey800
        : score >= 60 && score < 80
        ? const Color(0xFF955800)
        : scoreColor(score);
    final size = syllable ? 16.0 : 14.0;
    final scaler = MediaQuery.textScalerOf(context);
    return Semantics(
      excludeSemantics: true,
      label:
          '${syllable ? 'Âm tiết' : 'Âm vị'} $label, ${score == null ? 'chưa có điểm' : '${score.toStringAsFixed(1)} trên 100'}',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          spacing: 8,
          children: [
            SizedBox(
              width: scaler.scale(syllable ? 48 : 40),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: designText(
                    syllable ? 18 : 16,
                    weight: syllable ? FontWeight.w500 : FontWeight.w400,
                  ),
                ),
              ),
            ),
            Expanded(
              child: LinearProgressIndicator(
                value: (score ?? 0) / 100,
                minHeight: 6,
                borderRadius: AppRadius.xsRadius,
                color: barColor,
                backgroundColor: AppColors.grey100,
              ),
            ),
            SizedBox(
              width: scaler.scale(30),
              child: Text(
                score?.round().toString() ?? '—',
                textAlign: TextAlign.right,
                style: designText(
                  size,
                  weight: FontWeight.w500,
                  color: scoreColorForText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PronunciationUnit extends StatelessWidget {
  const _PronunciationUnit({
    required this.symbol,
    required this.score,
    required this.isIpa,
  });

  final String symbol;
  final double? score;
  final bool isIpa;

  @override
  Widget build(BuildContext context) {
    final value = score;
    final label = symbol.isEmpty
        ? '—'
        : isIpa
        ? '/$symbol/'
        : symbol;
    final background = switch (value) {
      null => AppColors.grey50,
      < 60 => AppColors.error0,
      < 80 => AppColors.warning0,
      _ => AppColors.primary25,
    };
    final color = switch (value) {
      null => AppColors.grey800,
      >= 60 && < 80 => const Color(0xFF955800),
      _ => scoreColor(value),
    };
    return Semantics(
      excludeSemantics: true,
      label:
          '$label, ${value == null ? 'chưa có điểm' : '${value.toStringAsFixed(1)} trên 100'}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: background,
          borderRadius: AppRadius.tagRadius,
        ),
        child: Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(label, style: designText(16, weight: FontWeight.w500)),
            Text(
              value?.toStringAsFixed(1) ?? '—',
              style: designText(13, weight: FontWeight.w600, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactWordQuickMeaningCard extends StatefulWidget {
  const _CompactWordQuickMeaningCard({
    required this.hostContext,
    required this.word,
    required this.ipa,
    required this.vocabulary,
    required this.apiClient,
    required this.tutor,
  });

  final BuildContext hostContext;
  final String word;
  final String ipa;
  final VocabularyController? vocabulary;
  final ApiClient? apiClient;
  final AiTutorController? tutor;

  @override
  State<_CompactWordQuickMeaningCard> createState() =>
      _CompactWordQuickMeaningCardState();
}

class _CompactWordQuickMeaningCardState
    extends State<_CompactWordQuickMeaningCard> {
  bool _loading = false;
  bool _saving = false;
  String? _meaning;
  String _phonetic = '';
  String _pos = '';
  String _example = '';
  String _translation = '';
  String? _savedDeckName;
  String? _error;

  @override
  void initState() {
    super.initState();
    _phonetic = widget.ipa.isNotEmpty ? '/${widget.ipa}/' : '';
    unawaited(_lookup());
  }

  Future<void> _lookup() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    Json? data;
    final vocab = widget.vocabulary;
    if (vocab != null && vocab.active) {
      data = await vocab.lookupWord(widget.word);
    } else if (widget.apiClient != null) {
      data = await VocabularyController.lookupWordPublic(
        widget.apiClient!,
        widget.word,
      );
    }
    if (!mounted) return;
    String? meaning;
    var pos = '';
    var example = '';
    var translation = '';
    var phonetic = _phonetic;
    if (data != null) {
      final rawPhonetic = (data['phonetic'] as String? ?? '').trim();
      if (rawPhonetic.isNotEmpty) phonetic = rawPhonetic;
      for (final item in (data['meanings'] as List? ?? []).whereType<Map>()) {
        final def = (item['definition'] as String? ?? '').trim();
        if (def.isEmpty) continue;
        meaning = def;
        pos = (item['pos'] as String? ?? '').trim();
        example = (item['example'] as String? ?? '').trim();
        translation = (item['translation'] as String? ?? '').trim();
        break;
      }
    }
    setState(() {
      _loading = false;
      _meaning = meaning;
      _phonetic = phonetic;
      _pos = pos;
      _example = example;
      _translation = translation;
    });
  }

  Future<void> _saveToSpeakingDeck() async {
    final vocab = widget.vocabulary;
    final meaning = _meaning;
    if (vocab == null || !vocab.active || meaning == null || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final res = await vocab.saveReadingWord({
        'english': widget.word,
        'meaning': meaning,
        if (_phonetic.isNotEmpty) 'phonetic': _phonetic,
        if (_pos.isNotEmpty) 'partOfSpeech': _pos,
        if (_example.isNotEmpty) 'example': _example,
        if (_translation.isNotEmpty) 'translation': _translation,
      }, source: 'speaking');
      final deckName = ((res['deck'] as Map?)?['name'] as String? ?? '').trim();
      if (mounted) {
        setState(() {
          _savedDeckName = deckName.isNotEmpty ? deckName : 'Từ vựng Bài nói';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = vocab.message(e));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.grey100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.menu_book_outlined,
                size: 18,
                color: AppColors.primary700,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Nghĩa nhanh',
                  style: designHeading(15, color: AppColors.grey900),
                ),
              ),
              if (widget.tutor?.active == true)
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () {
                    final vocab = widget.vocabulary;
                    final tutor = widget.tutor;
                    final apiClient = widget.apiClient;
                    final hostContext = widget.hostContext;
                    Navigator.pop(context);
                    if (!hostContext.mounted) return;
                    unawaited(
                      showContextualWordLookup(
                        context: hostContext,
                        word: widget.word,
                        sentence: '',
                        source: 'speaking',
                        vocabulary: vocab,
                        tutor: tutor,
                        apiClient: apiClient,
                        openAiImmediately: true,
                      ),
                    );
                  },
                  child: const Text('Hỏi AI'),
                ),
            ],
          ),
          if (_loading) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(
              minHeight: 3,
              color: AppColors.primary500,
              backgroundColor: AppColors.primary50,
            ),
          ] else if (_meaning != null) ...[
            const SizedBox(height: 6),
            Text(
              _meaning!,
              style: designText(
                15,
                weight: FontWeight.w600,
                color: AppColors.grey900,
              ),
            ),
            if (_pos.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                _pos,
                style: designText(12, color: AppColors.grey700),
              ),
            ],
            if (_example.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                _example,
                style: designText(13, color: AppColors.grey800),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 6),
              Text(_error!, style: designText(12, color: AppColors.error200)),
            ],
            if (widget.vocabulary?.active == true) ...[
              const SizedBox(height: 10),
              CustomAppButton(
                text: _savedDeckName != null
                    ? 'Đã lưu vào: $_savedDeckName'
                    : _saving
                    ? 'Đang lưu…'
                    : 'Lưu vào Từ vựng Bài nói',
                isSecondary: _savedDeckName != null,
                onPressed: _savedDeckName != null || _saving
                    ? null
                    : _saveToSpeakingDeck,
              ),
            ],
          ] else ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Chưa có nghĩa từ điển cho từ này.',
                    style: designText(13, color: AppColors.grey700),
                  ),
                ),
                TextButton(
                  onPressed: _lookup,
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
