import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../shared/figma_widgets.dart';
import 'vocabulary_controller.dart';

class LessonVocabularySection extends StatefulWidget {
  const LessonVocabularySection({
    super.key,
    required this.items,
    required this.controller,
    required this.source,
    this.title,
    this.collapsible = false,
  });

  final List<Json> items;
  final VocabularyController? controller;
  final String source;
  final String? title;
  final bool collapsible;

  @override
  State<LessonVocabularySection> createState() =>
      _LessonVocabularySectionState();
}

class _LessonVocabularySectionState extends State<LessonVocabularySection> {
  final _saved = ValueNotifier<Set<String>>({});
  final _saving = ValueNotifier<Set<String>>({});
  late final _scroll = widget.collapsible
      ? ScrollController(keepScrollOffset: false)
      : null;

  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    if (controller != null) unawaited(_load(controller));
  }

  Future<void> _load(VocabularyController controller) async {
    try {
      final data = await controller.readingWords(source: widget.source);
      if (!mounted || !controller.active) return;
      _saved.value = {
        ..._saved.value,
        for (final item in (data['items'] as List? ?? []).whereType<Map>())
          readingWordSaveKey(
            item['english']?.toString() ?? '',
            item['meaning']?.toString() ?? '',
          ),
      };
    } catch (_) {
      // Keep the save action available if the background request fails.
    }
  }

  Future<void> _save(Json item) async {
    final controller = widget.controller!;
    final word = (item['word'] as String? ?? '').trim();
    final meaning = (item['meaning'] as String? ?? '').trim();
    if (word.isEmpty || meaning.isEmpty) return;
    final key = readingWordSaveKey(word, meaning);
    if (_saved.value.contains(key) || _saving.value.contains(key)) return;

    _saving.value = {..._saving.value, key};
    try {
      await controller.saveReadingWord({
        'english': word,
        'meaning': meaning,
        for (final field in [
          'phonetic',
          'partOfSpeech',
          'example',
          'translation',
          'imageUrl',
        ])
          if (item[field] case final String value when value.trim().isNotEmpty)
            field: value.trim(),
      }, source: widget.source);
      if (mounted && controller.active) _saved.value = {..._saved.value, key};
    } catch (error) {
      if (!mounted || !controller.active) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiFailure
                ? error.message
                : context.tr('vocabulary.lessonSection.saveError'),
          ),
        ),
      );
    } finally {
      if (mounted) _saving.value = {..._saving.value}..remove(key);
    }
  }

  @override
  Widget build(BuildContext context) => KeyVocabularySection(
    items: widget.items,
    compact: true,
    header: PracticeSectionHeader(
      icon: 'home-v2/imgVuesaxBulkBook',
      title: widget.title ?? context.tr('vocabulary.lessonSection.defaultTitle'),
      trailing: PracticeCountBadge(
        context.tr(
          'common.shared.wordCount',
          args: <String, Object?>{'count': widget.items.length},
        ),
      ),
    ),
    savedWordKeysListenable: _saved,
    savingWordKeysListenable: _saving,
    onSaveWord: widget.controller == null ? null : _save,
    expandableListController: _scroll,
  );

  @override
  void dispose() {
    _saved.dispose();
    _saving.dispose();
    _scroll?.dispose();
    super.dispose();
  }
}
