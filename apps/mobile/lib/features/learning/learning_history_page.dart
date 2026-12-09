import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/history_controls.dart';
import 'learning_controller.dart';
import 'learning_pages.dart';
import 'learning_repository.dart';
import 'learning_widgets.dart';
import 'progress_charts_widgets.dart'
    show ProgressActivityItem, ProgressActivityRow;

class LearningHistoryPage extends StatefulWidget {
  const LearningHistoryPage({
    super.key,
    required this.controller,
    this.kind,
    this.extraActivities = const <ProgressActivityItem>[],
    this.showSkillFilters = false,
  });
  final LearningController controller;
  final String? kind;
  final List<ProgressActivityItem> extraActivities;
  final bool showSkillFilters;
  @override
  State<LearningHistoryPage> createState() => _LearningHistoryPageState();
}

class _LearningHistoryPageState extends State<LearningHistoryPage> {
  static const _maxSelection = 100;
  static const List<(String key, String labelKey)> _skillFilters = [
    ('ALL', 'learning.history.filterAll'),
    ('READING', 'learning.history.filterReading'),
    ('LISTENING', 'learning.history.filterListening'),
    ('GRAMMAR', 'learning.history.filterGrammar'),
    ('VOCABULARY', 'learning.history.filterVocabulary'),
    ('SPEAKING', 'learning.history.filterSpeaking'),
    ('WRITING', 'learning.history.filterWriting'),
  ];
  final items = <Json>[];
  final _selected = <String>{};
  String _selectedSkill = 'ALL';
  String? cursor, error;
  bool loading = true, hasMore = true;
  bool _requesting = false;
  bool _hiding = false;
  bool _selecting = false;
  int _epoch = 0;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool reset = false}) async {
    if (_requesting && !reset) return;
    final epoch = reset ? ++_epoch : _epoch;
    _requesting = true;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await widget.controller.repository.history(
        cursor: reset ? null : cursor,
        kind: widget.kind,
      );
      if (!mounted || !widget.controller.active || epoch != _epoch) return;
      setState(() {
        if (reset) items.clear();
        items.addAll(learningItems(result['items']));
        cursor = result['nextCursor'] as String?;
        hasMore = cursor != null;
      });
    } catch (e) {
      if (mounted && widget.controller.active && epoch == _epoch) {
        setState(
          () => error = e is ApiFailure
              ? e.message
              : context.tr('learning.history.loadFailed'),
        );
      }
    } finally {
      if (mounted && epoch == _epoch) {
        _requesting = false;
        setState(() => loading = false);
      }
    }
  }

  void _endSelection() => setState(() {
    _selecting = false;
    _selected.clear();
  });

  void _toggleSelection(String id) {
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
    });
  }

  Future<void> _hideHistory(List<Json> targets, {bool batch = false}) async {
    final controller = widget.controller;
    if (_hiding || targets.isEmpty || !controller.active) return;
    final count = targets.length;
    final confirmed = await confirmHistoryHide(
      context,
      count: count,
      preview: [
        for (final item in targets.take(2))
          (title: _historyTitle(item), date: _historyDate(item, compact: true)),
      ],
    );
    if (confirmed != true || !mounted || !controller.active) return;

    final ids = targets.map((row) => row['id'] as String).toList();
    final removed = ids.toSet();
    setState(() => _hiding = true);
    try {
      if (batch) {
        await controller.repository.hideHistoryBatch(ids);
      } else {
        await controller.repository.hideHistory(ids.single);
      }
      if (!controller.active) return;
      controller.invalidateHome();
      unawaited(controller.loadCatalogue());
      if (!mounted) return;
      setState(() {
        items.removeWhere((row) => removed.contains(row['id']));
        _selected.clear();
        _selecting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(historyHiddenMessage(count));
      await load(reset: true);
    } catch (e) {
      if (!mounted || !controller.active) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is ApiFailure
                ? e.message
                : context.tr('learning.history.hideFailed'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _hiding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final title = switch (widget.kind) {
      'LISTENING' => context.tr('learning.history.listeningTitle'),
      'READING' => context.tr('learning.history.readingTitle'),
      _ => context.tr('learning.history.title'),
    };
    final bool showFilters =
        widget.kind == null &&
        (widget.showSkillFilters || widget.extraActivities.isNotEmpty);
    final List<({int sortMs, int order, Json? lesson, ProgressActivityItem? extra})>
    visibleEntries = [];
    var orderIdx = 0;
    for (final item in items) {
      final itemKind =
          ((item['lesson'] as Map?)?['kind']?.toString() ?? '').toUpperCase();
      if (showFilters &&
          _selectedSkill != 'ALL' &&
          itemKind != _selectedSkill) {
        continue;
      }
      final rawTs =
          item['submittedAt'] as String? ?? item['updatedAt'] as String?;
      final parsedTs = rawTs != null ? DateTime.tryParse(rawTs) : null;
      final vnTs = parsedTs?.toUtc().add(const Duration(hours: 7));
      visibleEntries.add((
        sortMs: vnTs == null
            ? 0
            : DateTime.utc(
                vnTs.year,
                vnTs.month,
                vnTs.day,
                vnTs.hour,
                vnTs.minute,
                vnTs.second,
                vnTs.millisecond,
              ).millisecondsSinceEpoch,
        order: orderIdx++,
        lesson: item,
        extra: null,
      ));
    }
    if (showFilters && !_selecting) {
      for (final extra in widget.extraActivities) {
        final key = extra.skillKey.toUpperCase();
        if (_selectedSkill != 'ALL' && key != _selectedSkill) continue;
        final ts = extra.timestamp;
        visibleEntries.add((
          sortMs: ts == null
              ? 0
              : DateTime.utc(
                  ts.year,
                  ts.month,
                  ts.day,
                  ts.hour,
                  ts.minute,
                  ts.second,
                  ts.millisecond,
                ).millisecondsSinceEpoch,
          order: orderIdx++,
          lesson: null,
          extra: extra,
        ));
      }
      if (widget.extraActivities.isNotEmpty) {
        visibleEntries.sort((a, b) {
          final cmp = b.sortMs.compareTo(a.sortMs);
          return cmp != 0 ? cmp : a.order.compareTo(b.order);
        });
      }
    }
    final bool lessonFilterActive =
        !showFilters ||
        _selectedSkill == 'ALL' ||
        const {'READING', 'LISTENING', 'GRAMMAR'}.contains(_selectedSkill);

    return AiTutorScreenPolicy(
      visible: !_selecting,
      bottomClearance: 24,
      child: PopScope<void>(
        canPop: !_selecting && !_hiding,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selecting && !_hiding) _endSelection();
      },
      child: FigmaPage(
        title: title,
        titleStyle: historyHeading(20),
        headerPadding: AppSpacing.horizontal12,
        headerHeight:
            52 +
            (MediaQuery.textScalerOf(context).scale(20) - 20)
                    .clamp(0, double.infinity)
                    .toDouble() *
                2,
        leading: IconButton(
          tooltip: context.tr('learning.history.backTooltip'),
          onPressed: _hiding ? null : () => Navigator.maybePop(context),
          icon: const HistoryIcon(HistoryIcon.back),
        ),
        trailing: HistorySelectionAction(
          selecting: _selecting,
          onPressed: _hiding
              ? null
              : _selecting
              ? _endSelection
              : !loading && items.any((item) => item['status'] == 'COMPLETED')
              ? () => setState(() => _selecting = true)
              : null,
        ),
        bottom: _selecting
            ? HistorySelectionBar(
                count: _selected.length,
                saving: _hiding,
                duration: duration,
                onDelete: () => _hideHistory(
                  items
                      .where((item) => _selected.contains(item['id']))
                      .toList(),
                  batch: true,
                ),
              )
            : null,
        child: RefreshIndicator(
          notificationPredicate: (notification) =>
              !_selecting && !_hiding && notification.depth == 0,
          onRefresh: () => load(reset: true),
          child: ListView(
            padding: AppSpacing.fromLTRB(16, 16, 16, 12),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (showFilters) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var i = 0; i < _skillFilters.length; i++) ...[
                        if (i > 0) AppSpacing.gapW6,
                        ChoiceChip(
                          key: ValueKey('fullHistoryFilter_${_skillFilters[i].$1}'),
                          label: Text(context.tr(_skillFilters[i].$2)),
                          showCheckmark: false,
                          selected: _selectedSkill == _skillFilters[i].$1,
                          onSelected: _selecting
                              ? null
                              : (_) => setState(
                                  () => _selectedSkill = _skillFilters[i].$1,
                                ),
                          selectedColor: AppColors.primary50,
                          backgroundColor: AppColors.grey5,
                          side: AppBorders.side(_selectedSkill == _skillFilters[i].$1
                                ? AppColors.primary500
                                : AppColors.grey200),
                          labelStyle: historyText(
                            12.5,
                            weight: _selectedSkill == _skillFilters[i].$1
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: _selectedSkill == _skillFilters[i].$1
                                ? AppColors.primary700
                                : AppColors.grey800,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ],
                  ),
                ),
                AppSpacing.gapH12,
              ],
              if (error != null) LearningError(error!, retry: load),
              for (final entry in visibleEntries)
                Padding(
                  padding: AppSpacing.bottom10,
                  child: entry.lesson != null
                      ? _card(entry.lesson!, duration)
                      : ProgressActivityRow(
                          item: entry.extra!,
                          backgroundColor: AppColors.grey5,
                        ),
                ),
              if (loading) const Center(child: CircularProgressIndicator()),
              if (!loading && error == null && visibleEntries.isEmpty)
                learningBody(context.tr('learning.history.empty')),
              if (!loading &&
                  hasMore &&
                  lessonFilterActive &&
                  items.isNotEmpty)
                TextButton(
                  onPressed: _hiding ? null : load,
                  child: Text(context.tr('learning.history.loadMore')),
                ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _card(Json item, Duration duration) {
    final id = item['id'] as String;
    final title = _historyTitle(item);
    final completed = item['status'] == 'COMPLETED';
    final selected = _selected.contains(id);
    final allowToggle =
        !_hiding && completed && (selected || _selected.length < _maxSelection);
    final result = item['result'] as Map?;
    final score = completed
        ? context.tr(
            'learning.history.correctCount',
            args: {
              'correct': result?['correctCount'],
              'total': result?['totalQuestions'],
            },
          )
        : context.tr('learning.history.inProgressContinue');
    return AnimatedContainer(
      key: ValueKey('learning-history-$id'),
      duration: duration,
      curve: Curves.easeOutCubic,
      constraints: const BoxConstraints(minHeight: 80),
      decoration: BoxDecoration(
        color: selected ? AppColors.primary25 : AppColors.grey5,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.solid(selected ? AppColors.primary200 : AppColors.grey100),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: AppRadius.cardRadius,
          excludeFromSemantics: _selecting,
          onLongPress: !_hiding && !_selecting && completed
              ? () => _hideHistory([item])
              : null,
          onTap: _hiding
              ? null
              : _selecting
              ? (allowToggle ? () => _toggleSelection(id) : null)
              : () async {
                  await openLearningLesson(
                    context,
                    widget.controller,
                    attemptId: id,
                  );
                  if (mounted) await load(reset: true);
                },
          child: Padding(
            padding: AppSpacing.all15,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: historyHeading(18)),
                      AppSpacing.gapH6,
                      Text(
                        '$score  ·  ${_historyDate(item)}',
                        style: historyText(12, color: AppColors.grey800),
                      ),
                    ],
                  ),
                ),
                AppSpacing.gapW12,
                SizedBox.square(
                  dimension: 24,
                  child: _selecting
                      ? (completed
                            ? HistorySelectionMark(
                                key: ValueKey('learning-history-select-$id'),
                                title: title,
                                selected: selected,
                                onTap: allowToggle
                                    ? () => _toggleSelection(id)
                                    : null,
                              )
                            : null)
                      : const HistoryIcon(
                          HistoryIcon.next,
                          color: AppColors.grey800,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _historyTitle(Json item) => (item['lesson'] as Map)['title'] as String;

String _historyDate(Json item, {bool compact = false}) =>
    formatVietnamHistoryDate(
      item['submittedAt'] as String? ?? item['updatedAt'] as String?,
      compact: compact,
    );
