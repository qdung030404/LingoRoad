import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/history_controls.dart';
import '../learning/learning_widgets.dart';
import 'speaking_repository.dart';

class SpeakingHistoryEntry {
  const SpeakingHistoryEntry({
    required this.id,
    required this.title,
    required this.date,
    required this.details,
    required this.canHide,
  });

  final String id, title;
  final String? date;
  final List<String> details;
  final bool canHide;

  String dateLabel({bool compact = false}) =>
      formatSpeakingHistoryDate(date, compact: compact);
}

String formatSpeakingHistoryDate(String? value, {bool compact = false}) =>
    formatVietnamHistoryDate(value, compact: compact);

class SpeakingHistoryList extends StatefulWidget {
  const SpeakingHistoryList({
    super.key,
    required this.title,
    required this.emptyMessage,
    required this.active,
    required this.loadPage,
    required this.hide,
    required this.describe,
    required this.open,
    this.errorMessage,
    this.filter,
    this.onBack,
  });

  final String title, emptyMessage;
  final String? errorMessage;
  final bool Function() active;
  final Future<Json> Function(String? cursor) loadPage;
  final Future<void> Function(List<String>) hide;
  final SpeakingHistoryEntry Function(Json) describe;
  final Future<void> Function(String) open;
  final Widget Function(bool enabled)? filter;
  final VoidCallback? onBack;

  @override
  State<SpeakingHistoryList> createState() => _SpeakingHistoryListState();
}

class _SpeakingHistoryListState extends State<SpeakingHistoryList> {
  final _entries = <SpeakingHistoryEntry>[];
  final _selected = <String>{};
  String? _cursor, _error;
  bool _loading = false, _selecting = false, _hiding = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load({bool more = false}) async {
    if (!widget.active() || _loading || (more && _cursor == null)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await widget.loadPage(more ? _cursor : null);
      if (!mounted || !widget.active()) return;
      setState(() {
        if (!more) _entries.clear();
        _entries.addAll(speakingItems(page['items']).map(widget.describe));
        _cursor = page['nextCursor'] as String?;
      });
    } catch (_) {
      if (mounted && widget.active()) {
        setState(
          () => _error =
              widget.errorMessage ?? context.tr('speaking.history.loadError'),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _endSelection() => setState(() {
    _selecting = false;
    _selected.clear();
  });

  Future<void> _hide(List<SpeakingHistoryEntry> entries) async {
    if (entries.isEmpty || _loading || _hiding || !widget.active()) return;
    final count = entries.length;
    final confirmed = await confirmHistoryHide(
      context,
      count: count,
      retentionMessage: context.tr('speaking.history.retentionMessage'),
      preview: [
        for (final entry in entries.take(2))
          (title: entry.title, date: entry.dateLabel(compact: true)),
      ],
    );
    if (confirmed != true || !mounted || !widget.active()) return;

    final ids = entries.map((entry) => entry.id).toSet();
    setState(() => _hiding = true);
    try {
      await widget.hide(ids.toList());
      if (!mounted || !widget.active()) return;
      setState(() {
        _entries.removeWhere((entry) => ids.contains(entry.id));
        _selected.clear();
        _selecting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(historyHiddenMessage(count));
      await _load();
    } catch (error) {
      if (!mounted || !widget.active()) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiFailure
                ? error.message
                : context.tr('speaking.history.deleteError'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _hiding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active()) {
      return FigmaPage(
        title: widget.title,
        child: Center(
          child: Text(context.tr('errors.api.sessionChanged')),
        ),
      );
    }
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final back = widget.onBack ?? () => Navigator.maybePop(context);
    return PopScope<void>(
      canPop: !_selecting && !_hiding,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selecting && !_hiding) _endSelection();
      },
      child: FigmaPage(
        title: widget.title,
        titleStyle: historyHeading(20),
        headerHeight:
            64 +
            (MediaQuery.textScalerOf(context).scale(20) - 20)
                    .clamp(0, double.infinity)
                    .toDouble() *
                2,
        headerPadding: AppSpacing.horizontal12,
        leading: IconButton(
          tooltip: context.tr('common.actions.back'),
          icon: const HistoryIcon(HistoryIcon.back),
          onPressed: _hiding
              ? null
              : _selecting
              ? _endSelection
              : back,
        ),
        trailing: HistorySelectionAction(
          selecting: _selecting,
          onPressed: _hiding
              ? null
              : _selecting
              ? _endSelection
              : !_loading && _entries.any((entry) => entry.canHide)
              ? () => setState(() => _selecting = true)
              : null,
        ),
        bottom: _selecting
            ? HistorySelectionBar(
                count: _selected.length,
                saving: _hiding,
                duration: duration,
                onDelete: () => _hide(
                  _entries
                      .where((entry) => _selected.contains(entry.id))
                      .toList(),
                ),
              )
            : null,
        child: RefreshIndicator(
          notificationPredicate: (event) =>
              !_selecting && !_hiding && event.depth == 0,
          onRefresh: _load,
          child: ListView(
            padding: AppSpacing.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.s12,
            ),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (widget.filter case final filter?)
                Padding(
                  padding: AppSpacing.bottom16,
                  child: filter(!_selecting && !_loading && !_hiding),
                ),
              if (_error case final error?) ...[
                learningBody(error),
                TextButton(
                  onPressed: _hiding
                      ? null
                      : () => _load(more: _selecting && _cursor != null),
                  child: Text(context.tr('common.actions.retry')),
                ),
              ],
              if (!_loading && _error == null && _entries.isEmpty)
                learningBody(widget.emptyMessage),
              for (final entry in _entries)
                Padding(
                  padding: AppSpacing.bottom10,
                  child: _card(entry, duration),
                ),
              if (_loading) const Center(child: CircularProgressIndicator()),
              if (!_loading && _cursor != null)
                TextButton(
                  onPressed: _hiding ? null : () => _load(more: true),
                  child: Text(context.tr('speaking.history.loadMore')),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(SpeakingHistoryEntry entry, Duration duration) {
    final selected = _selected.contains(entry.id);
    final canToggle =
        entry.canHide && !_hiding && (selected || _selected.length < 100);
    void toggle() => setState(() {
      if (!_selected.remove(entry.id)) _selected.add(entry.id);
    });
    final date = entry.dateLabel();
    return AnimatedContainer(
      key: ValueKey('speaking-history-${entry.id}'),
      duration: duration,
      curve: Curves.easeOutCubic,
      constraints: const BoxConstraints(minHeight: 80),
      decoration: BoxDecoration(
        color: selected ? AppColors.primary25 : AppColors.grey5,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.solid(
          selected ? AppColors.primary200 : AppColors.grey100,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: AppRadius.cardRadius,
          excludeFromSemantics: _selecting,
          onLongPress: !_selecting && !_loading && !_hiding && entry.canHide
              ? () => _hide([entry])
              : null,
          onTap: _hiding
              ? null
              : _selecting
              ? (canToggle ? toggle : null)
              : () async {
                  if (!widget.active()) return;
                  await widget.open(entry.id);
                  if (mounted) await _load();
                },
          child: Padding(
            padding: AppSpacing.all15,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.title, style: historyHeading(18)),
                      for (final detail in [
                        ...entry.details,
                        if (date.isNotEmpty) date,
                      ])
                        Padding(
                          padding: AppSpacing.top4,
                          child: Text(
                            detail,
                            style: historyText(12, color: AppColors.grey800),
                          ),
                        ),
                    ],
                  ),
                ),
                AppSpacing.gapW12,
                SizedBox.square(
                  dimension: 24,
                  child: _selecting
                      ? (entry.canHide
                            ? HistorySelectionMark(
                                key: ValueKey(
                                  'speaking-history-select-${entry.id}',
                                ),
                                title: entry.title,
                                selected: selected,
                                onTap: canToggle ? toggle : null,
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
