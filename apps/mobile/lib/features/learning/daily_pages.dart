import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mobile/core/learning_sounds.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/notched_step_slider.dart';
import 'daily_learning.dart';
import 'learning_controller.dart';
import 'learning_pages.dart';
import 'learning_repository.dart';
import 'learning_widgets.dart';

part 'daily_pages_timeline.dart';
part 'daily_preferences_sheet.dart';

String formatCompactDailyStudyTime(
  int seconds,
  int goalMinutes, {
  BuildContext? context,
}) {
  String tr(String key, Map<String, Object?> args) => context != null
      ? context.tr(key, args: args)
      : AppLocalizations.current.tr(key, args: args);
  if (seconds <= 0) {
    return tr('learning.daily.compactTimeZero', <String, Object?>{
      'goal': goalMinutes,
    });
  }
  if (seconds < 60) {
    return tr('learning.daily.compactTimeSeconds', <String, Object?>{
      'seconds': seconds,
      'goal': goalMinutes,
    });
  }
  final mins = seconds ~/ 60;
  final rem = seconds % 60;
  if (rem == 0 || mins >= goalMinutes) {
    return tr('learning.daily.compactTimeMinutes', <String, Object?>{
      'minutes': mins,
      'goal': goalMinutes,
    });
  }
  return tr('learning.daily.compactTimeMinutesSeconds', <String, Object?>{
    'minutes': mins,
    'seconds': rem,
    'goal': goalMinutes,
  });
}

class DailyPlanCard extends StatefulWidget {
  const DailyPlanCard({
    super.key,
    required this.learning,
    this.showActivitySummary = true,
    this.defaultCefrLevel,
    this.onReviewVocabulary,
    this.onOpenSpeakingTopic,
    this.onOpenWritingItem,
  });

  final LearningController learning;
  final bool showActivitySummary;
  final String? defaultCefrLevel;
  final VoidCallback? onReviewVocabulary;
  final Future<void> Function(Json item)? onOpenSpeakingTopic;
  final Future<void> Function(String itemId)? onOpenWritingItem;

  @override
  State<DailyPlanCard> createState() => _DailyPlanCardState();
}

class _DailyPlanCardState extends State<DailyPlanCard> {
  static const int _collapsedStepLimit = 3;

  bool _expandedCompleted = false;
  bool _expandedUpcoming = false;

  LearningController get learning => widget.learning;
  bool get showActivitySummary => widget.showActivitySummary;
  String? get defaultCefrLevel => widget.defaultCefrLevel;
  VoidCallback? get onReviewVocabulary => widget.onReviewVocabulary;
  Future<void> Function(Json item)? get onOpenSpeakingTopic =>
      widget.onOpenSpeakingTopic;
  Future<void> Function(String itemId)? get onOpenWritingItem =>
      widget.onOpenWritingItem;

  String? _resolveLessonCefr(Json item) {
    final direct = (item['cefrLevel'] as String?)?.trim();
    if (direct != null && direct.isNotEmpty) return direct;
    final lessonId = item['lessonId'] as String?;
    if (lessonId != null) {
      for (final lesson in learning.lessons) {
        if (lesson.id == lessonId &&
            lesson.cefrLevel != null &&
            lesson.cefrLevel!.trim().isNotEmpty) {
          return lesson.cefrLevel!.trim();
        }
      }
    }
    final fallback = defaultCefrLevel?.trim();
    if (fallback != null &&
        const {'A1', 'A2', 'B1', 'B2', 'C1', 'C2'}.contains(fallback)) {
      return fallback;
    }
    return null;
  }

  int _dueVocabularyCount() {
    final totals = learning.vocabulary?.summary?['totals'];
    if (totals is! Map) return 0;
    final total = (totals['totalWords'] as num? ?? 0).toInt();
    final remembered = (totals['rememberedWords'] as num? ?? 0).toInt();
    return (total - remembered).clamp(0, 999999);
  }

  @override
  Widget build(BuildContext context) {
    final daily = learning.daily!;
    final plan = daily.plan;
    final today = daily.today;
    final seconds = (today['activeSeconds'] as num? ?? 0).toInt();
    final goal =
        (today['dailyGoalMinutes'] as num? ??
                daily.preferences?['dailyGoalMinutes'] as num? ??
                10)
            .toInt();
    final ratio = goal > 0 ? (seconds / (goal * 60)).clamp(0.0, 1.0) : 0.0;
    final rawItems = plan == null
        ? const <Json>[]
        : learningItems(plan['items']);
    final seenStepKeys = <String>{};
    final items = <Json>[
      for (final item in rawItems)
        if (seenStepKeys.add(
          '${item['kind'] ?? ''}:${item['lessonId'] ?? item['id'] ?? ''}',
        ))
          item,
    ];
    final firstIncompleteIndex = items.indexWhere(
      (item) => item['completed'] != true,
    );
    final dueWords = onReviewVocabulary == null ? 0 : _dueVocabularyCount();
    final showSrsStep = plan != null && dueWords > 0;
    final srsMinutes = ((dueWords / 5).round()).clamp(1, 15);
    final allSteps = <({_TimelineStepState state, Widget card})>[
      if (plan != null) ...[
        for (var i = 0; i < items.length; i++)
          (
            state: items[i]['completed'] == true
                ? _TimelineStepState.completed
                : (i == firstIncompleteIndex
                      ? _TimelineStepState.active
                      : _TimelineStepState.upcoming),
            card: _buildLessonStepCard(
              context,
              item: items[i],
              isActive: i == firstIncompleteIndex,
            ),
          ),
        if (showSrsStep)
          (
            state: firstIncompleteIndex == -1
                ? _TimelineStepState.active
                : _TimelineStepState.upcoming,
            card: _buildSrsStepCard(
              dueWords: dueWords,
              estimatedMinutes: srsMinutes,
              isActive: firstIncompleteIndex == -1,
            ),
          ),
      ],
    ];
    final canCollapse =
        !showActivitySummary && allSteps.length > _collapsedStepLimit;
    final activeStepIndex = allSteps.indexWhere(
      (step) => step.state == _TimelineStepState.active,
    );
    // Keep the next actionable step (or latest completed steps if all done)
    // in the collapsed preview, splitting hidden completed vs upcoming steps.
    final collapsedStart = !canCollapse
        ? 0
        : (activeStepIndex == -1
              ? allSteps.length - _collapsedStepLimit
              : (activeStepIndex >= _collapsedStepLimit
                    ? activeStepIndex.clamp(
                        0,
                        allSteps.length - _collapsedStepLimit,
                      )
                    : 0));
    final collapsedEnd = !canCollapse
        ? allSteps.length
        : (collapsedStart + _collapsedStepLimit).clamp(0, allSteps.length);
    final topHiddenSteps = canCollapse && collapsedStart > 0
        ? allSteps.sublist(0, collapsedStart)
        : const <({_TimelineStepState state, Widget card})>[];
    final middleSteps = canCollapse
        ? allSteps.sublist(collapsedStart, collapsedEnd)
        : allSteps;
    final bottomHiddenSteps = canCollapse && collapsedEnd < allSteps.length
        ? allSteps.sublist(collapsedEnd)
        : const <({_TimelineStepState state, Widget card})>[];
    final hiddenAboveCount = topHiddenSteps.length;
    final hiddenBelowCount = bottomHiddenSteps.length;
    final showTopExpand = canCollapse && !_expandedCompleted && hiddenAboveCount > 0;
    final showBottomExpand =
        canCollapse && !_expandedUpcoming && hiddenBelowCount > 0;

    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final double headerBadgeSize = narrow ? 36 : 40;
    final bool prefsDisabled = daily.preferences == null;

    return DashboardCard(
      radius: AppRadius.cardRadius,
      padding: AppSpacing.all(narrow ? 12 : 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: headerBadgeSize,
                height: headerBadgeSize,
                decoration: const BoxDecoration(
                  color: AppColors.mint95,
                  borderRadius: AppRadius.cardSm,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.route_rounded,
                  size: narrow ? 20 : 22,
                  color: AppColors.primary700,
                ),
              ),
              AppSpacing.gapW(narrow ? 9 : 11),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      context.tr('learning.daily.todayRouteTitle'),
                      maxLines: 1,
                      softWrap: false,
                      style: designHeading(
                        narrow ? 15.5 : 17.5,
                        color: AppColors.grey900,
                        height: 1.25,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              AppSpacing.gapW8,
              Material(
                color: prefsDisabled ? AppColors.grey50 : AppColors.mint30,
                shape: StadiumBorder(
                  side: AppBorders.side(
                    prefsDisabled ? AppColors.grey200 : AppColors.mint220,
                    width: 1.15,
                  ),
                ),
                child: InkWell(
                  key: const Key('dailyPreferences'),
                  customBorder: const StadiumBorder(),
                  onTap: prefsDisabled
                      ? null
                      : () => showDailyPreferencesSheet(context, learning),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 34),
                    child: Padding(
                      padding: AppSpacing.symmetric(horizontal: 12, vertical: 6),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          context.tr('learning.daily.adjust'),
                          maxLines: 1,
                          softWrap: false,
                          style: designText(
                            13,
                            weight: FontWeight.w700,
                            color: prefsDisabled
                                ? AppColors.grey400
                                : AppColors.primary700,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.gapH14,
          if (daily.loading && plan == null) ...[
            const Padding(
              padding: AppSpacing.vertical12,
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          if (daily.error != null) ...[
            LearningError(daily.error!, retry: daily.refresh),
            AppSpacing.gapH12,
          ],
          if (showActivitySummary) ...[
            Container(
              padding: AppSpacing.all12,
              decoration: BoxDecoration(
                color: AppColors.mint30,
                borderRadius: AppRadius.cardSm,
                border: AppBorders.solid(AppColors.mint165),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr(
                      'learning.daily.recordedMinutesSummary',
                      args: <String, Object?>{
                        'minutes': seconds ~/ 60,
                        'seconds': seconds % 60,
                        'goal': goal,
                      },
                    ),
                    key: const Key('dailyActiveMinutes'),
                    style:
                        designText(
                          13.5,
                          weight: FontWeight.w600,
                          color: AppColors.grey900,
                        ).copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  AppSpacing.gapH8,
                  ClipRRect(
                    borderRadius: AppRadius.pill,
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 7,
                      backgroundColor: AppColors.mint150,
                      color: AppColors.primary500,
                    ),
                  ),
                  if (today['goalMet'] == true) ...[
                    AppSpacing.gapH8,
                    Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: AppColors.primary700,
                        ),
                        AppSpacing.gapW6,
                        Flexible(
                          child: Text(
                            context.tr('learning.daily.goalMetToday'),
                            key: const Key('dailyGoalMet'),
                            style: designText(
                              13,
                              weight: FontWeight.w700,
                              color: AppColors.primary700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (plan != null) ...[
              AppSpacing.gapH14,
              Text(
                context.tr(
                  'learning.daily.taskProgressSummary',
                  args: <String, Object?>{
                    'completed': plan['completedCount'],
                    'total': plan['totalCount'],
                    'minutes': plan['estimatedMinutes'],
                  },
                ),
                key: const Key('dailyTaskProgress'),
                style: designText(
                  12.5,
                  weight: FontWeight.w600,
                  color: AppColors.grey700,
                ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
              AppSpacing.gapH12,
            ],
          ],
          if (plan != null)
            Column(
              key: showActivitySummary
                  ? null
                  : const Key('dailyTaskProgress'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (canCollapse && hiddenAboveCount > 0) ...[
                  _AnimatedTimelineControlSwitcher(
                    child: showTopExpand
                        ? _DailySkeletonStackRow(
                            key: const ValueKey('dailyTopExpandControl'),
                            placement: _DailySkeletonPlacement.top,
                            buttonKey: const Key('dailyExpandCompleted'),
                            hiddenCount: hiddenAboveCount,
                            onExpand: () =>
                                setState(() => _expandedCompleted = true),
                          )
                        : _DailyCollapseButton(
                            key: const ValueKey('dailyTopCollapseControl'),
                            buttonKey: const Key('dailyCollapseCompleted'),
                            label: context.tr(
                              'learning.daily.collapseCompleted',
                            ),
                            icon: Icons.keyboard_arrow_down_rounded,
                            padding: AppSpacing.only(bottom: 12),
                            onTap: () =>
                                setState(() => _expandedCompleted = false),
                          ),
                  ),
                  _AnimatedTimelineSection(
                    expanded: _expandedCompleted,
                    axisAlignment: 1.0,
                    slideOffsetY: -0.04,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < topHiddenSteps.length; i++)
                          _DailyTimelineRow(
                            stepNumber: i + 1,
                            isFirst: i == 0,
                            isLast: false,
                            state: topHiddenSteps[i].state,
                            child: topHiddenSteps[i].card,
                          ),
                      ],
                    ),
                  ),
                ],
                for (var i = 0; i < middleSteps.length; i++)
                  _DailyTimelineRow(
                    stepNumber: collapsedStart + i + 1,
                    isFirst: collapsedStart == 0 && i == 0,
                    isLast:
                        collapsedEnd == allSteps.length &&
                        i == middleSteps.length - 1,
                    state: middleSteps[i].state,
                    child: middleSteps[i].card,
                  ),
                if (canCollapse && hiddenBelowCount > 0) ...[
                  _AnimatedTimelineSection(
                    expanded: _expandedUpcoming,
                    axisAlignment: -1.0,
                    slideOffsetY: -0.04,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < bottomHiddenSteps.length; i++)
                          _DailyTimelineRow(
                            stepNumber: collapsedEnd + i + 1,
                            isFirst: false,
                            isLast: i == bottomHiddenSteps.length - 1,
                            state: bottomHiddenSteps[i].state,
                            child: bottomHiddenSteps[i].card,
                          ),
                      ],
                    ),
                  ),
                  _AnimatedTimelineControlSwitcher(
                    child: showBottomExpand
                        ? _DailySkeletonStackRow(
                            key: const ValueKey('dailyBottomExpandControl'),
                            placement: _DailySkeletonPlacement.bottom,
                            buttonKey: const Key('dailyExpandSkeleton'),
                            hiddenCount: hiddenBelowCount,
                            onExpand: () =>
                                setState(() => _expandedUpcoming = true),
                          )
                        : _DailyCollapseButton(
                            key: const ValueKey('dailyBottomCollapseControl'),
                            buttonKey: const Key('dailyCollapseSteps'),
                            label: context.tr('learning.daily.collapseSteps'),
                            icon: Icons.keyboard_arrow_up_rounded,
                            padding: AppSpacing.top12,
                            onTap: () =>
                                setState(() => _expandedUpcoming = false),
                          ),
                  ),
                ],
                if ((plan['totalCount'] as num? ?? 0) == 0 && !showSrsStep)
                  learningBody(
                    context.tr('learning.daily.noMatchingLessons'),
                    size: 14,
                  ),
                if (showActivitySummary &&
                    (plan['estimatedMinutes'] as num? ?? 0) < goal) ...[
                  AppSpacing.gapH10,
                  learningBody(
                    context.tr('learning.daily.lessThanGoalHint'),
                    size: 12,
                  ),
                ],
              ],
            ),
          if (showActivitySummary &&
              (learning.activity?.pendingSeconds ?? 0) > 0) ...[
            AppSpacing.gapH8,
            Text(
              context.tr(
                'learning.daily.pendingSyncSeconds',
                args: <String, Object?>{
                  'seconds': learning.activity!.pendingSeconds,
                },
              ),
              style: designText(12, color: AppColors.grey700),
            ),
          ],
          if (learning.activity?.error != null) ...[
            AppSpacing.gapH10,
            LearningError(
              learning.activity!.error!,
              retry: () => learning.activity!.flush(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLessonStepCard(
    BuildContext context, {
    required Json item,
    required bool isActive,
  }) {
    final lessonId = item['lessonId'] as String;
    final completed = item['completed'] == true;
    final title = item['title'] as String? ?? '';
    final kind = item['kind'] as String? ?? '';
    final isSpeaking = kind == 'SPEAKING';
    final isRoleplay = isSpeaking && item['conversationKind'] == 'ROLEPLAY';
    final isWriting = kind == 'WRITING';
    final kindLabel = isSpeaking
        ? context.tr('learning.daily.speakingLabel')
        : isWriting
        ? context.tr('learning.daily.writingLabel')
        : learningKindLabel(kind);
    final minutes = (item['estimatedMinutes'] as num? ?? 5).toInt();
    final reason = (item['reason'] as String? ?? '').trim();
    final cefr = isSpeaking && !isRoleplay ? null : _resolveLessonCefr(item);
    final badgeLabel = cefr == null ? kindLabel : '$kindLabel $cefr';

    void handleOpen() {
      if (isSpeaking) {
        onOpenSpeakingTopic?.call(item);
        return;
      }
      if (isWriting) {
        onOpenWritingItem?.call(lessonId);
        return;
      }
      if (!completed && kind == 'GRAMMAR' && learning.grammar != null) {
        openUncompletedGrammarCard(
          context,
          learning,
          lessonId: lessonId,
          grammarTopicCode: item['grammarTopicCode'] as String?,
          title: title,
        );
        return;
      }
      openLearningLesson(
        context,
        learning,
        lessonId: lessonId,
        attemptId: completed ? item['completedAttemptId'] as String? : null,
      );
    }

    if (completed) {
      return Material(
        color: AppColors.grey25,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardSm,
          side: AppBorders.side(AppColors.grey100),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('daily-plan-$lessonId'),
          onTap: handleOpen,
          child: Padding(
            padding: AppSpacing.symmetric(horizontal: 12, vertical: 8.5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      designText(
                        14,
                        weight: FontWeight.w600,
                        color: AppColors.grey700,
                        height: 1.25,
                      ).copyWith(
                        decoration: TextDecoration.lineThrough,
                        decorationColor: AppColors.grey500,
                      ),
                ),
                AppSpacing.gapH2,
                Text(
                  context.tr(
                    'learning.daily.completedStatus',
                    args: <String, Object?>{'kind': kindLabel},
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    12,
                    color: AppColors.grey500,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (isActive) {
      final hasFocusReason =
          reason.isNotEmpty &&
          reason != 'Bài mới' &&
          reason != 'Chủ đề luyện nói' &&
          reason != 'Tiếp tục lộ trình';
      return Material(
        color: AppColors.mint30,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardLgRadius,
          side: AppBorders.side(AppColors.primary500, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('daily-plan-$lessonId'),
          onTap: handleOpen,
          child: Padding(
            padding: AppSpacing.allMd,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr(
                          'learning.daily.nextStepMinutes',
                          args: <String, Object?>{'minutes': minutes},
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: designText(
                          13,
                          weight: FontWeight.w800,
                          color: AppColors.primary700,
                        ).copyWith(letterSpacing: 0.3),
                      ),
                    ),
                    AppSpacing.gapW8,
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 140),
                      child: Container(
                        padding: AppSpacing.pillMdPadding,
                        decoration: BoxDecoration(
                          color: AppColors.primary50,
                          borderRadius: AppRadius.tagRadius,
                        ),
                        child: Text(
                          badgeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: designText(
                            13,
                            weight: FontWeight.w700,
                            color: AppColors.primary700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                AppSpacing.gapH12,
                Text(title, style: designHeading(19.5, height: 1.3)),
                if (hasFocusReason) ...[
                  AppSpacing.gapH6,
                  Text(
                    reason,
                    style: designText(
                      14,
                      color: AppColors.grey800,
                      height: 1.3,
                    ),
                  ),
                ],
                AppSpacing.gapH16,
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: handleOpen,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.grey900,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                      padding: AppSpacing.horizontal18,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            isRoleplay
                                ? context.tr('speaking.roleplay.startRoleplay')
                                : isSpeaking
                                ? context.tr('learning.daily.startSpeaking')
                                : isWriting
                                ? context.tr('learning.daily.startWriting')
                                : context.tr('learning.daily.startThisLesson'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              15.5,
                              weight: FontWeight.w700,
                              color: AppColors.white,
                            ),
                          ),
                        ),
                        AppSpacing.gapW8,
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: AppColors.white,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final subtitle = isRoleplay
        ? context.tr(
            'learning.daily.lessonSubtitleWithReason',
            args: <String, Object?>{
              'kind': badgeLabel,
              'reason': context.tr('speaking.roleplay.title'),
              'minutes': minutes,
            },
          )
        : isSpeaking
        ? context.tr(
            'learning.daily.speakingTopicSubtitle',
            args: <String, Object?>{'minutes': minutes},
          )
        : isWriting
        ? (reason.isNotEmpty && reason != 'Bài mới'
              ? context.tr(
                  'learning.daily.writingSubtitleWithReason',
                  args: <String, Object?>{
                    'badge': badgeLabel,
                    'reason': reason,
                    'minutes': minutes,
                  },
                )
              : context.tr(
                  'learning.daily.writingSubtitle',
                  args: <String, Object?>{
                    'badge': badgeLabel,
                    'minutes': minutes,
                  },
                ))
        : reason.isNotEmpty &&
              reason != 'Bài mới' &&
              reason != 'Tiếp tục lộ trình'
        ? context.tr(
            'learning.daily.lessonSubtitleWithReason',
            args: <String, Object?>{
              'kind': kindLabel,
              'reason': reason,
              'minutes': minutes,
            },
          )
        : context.tr(
            'learning.daily.lessonSubtitle',
            args: <String, Object?>{'kind': kindLabel, 'minutes': minutes},
          );

    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardRadius,
        side: AppBorders.side(AppColors.grey100, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('daily-plan-$lessonId'),
        onTap: handleOpen,
        child: Padding(
          padding: AppSpacing.inputPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: designHeading(16.5, height: 1.3)),
              AppSpacing.gapH4,
              Text(
                subtitle,
                style: designText(
                  14,
                  color: AppColors.grey700,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSrsStepCard({
    required int dueWords,
    required int estimatedMinutes,
    required bool isActive,
  }) {
    if (isActive) {
      return Material(
        color: AppColors.mint30,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardLgRadius,
          side: AppBorders.side(AppColors.primary500, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('daily-plan-srs-due'),
          onTap: onReviewVocabulary,
          child: Padding(
            padding: AppSpacing.allMd,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr(
                          'learning.daily.nextStepApproxMinutes',
                          args: <String, Object?>{'minutes': estimatedMinutes},
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: designText(
                          13,
                          weight: FontWeight.w800,
                          color: AppColors.primary700,
                        ).copyWith(letterSpacing: 0.3),
                      ),
                    ),
                    AppSpacing.gapW8,
                    Container(
                      padding: AppSpacing.pillMdPadding,
                      decoration: BoxDecoration(
                        color: AppColors.primary50,
                        borderRadius: AppRadius.tagRadius,
                      ),
                      child: Text(
                        context.tr('learning.daily.srsTag'),
                        style: designText(
                          13,
                          weight: FontWeight.w700,
                          color: AppColors.primary700,
                        ),
                      ),
                    ),
                  ],
                ),
                AppSpacing.gapH12,
                Text(
                  context.tr(
                    'learning.daily.srsDueTitle',
                    args: <String, Object?>{'count': dueWords},
                  ),
                  style: designHeading(19.5, height: 1.3),
                ),
                AppSpacing.gapH16,
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: onReviewVocabulary,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.grey900,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                      padding: AppSpacing.horizontal18,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            context.tr('learning.daily.startSrsReview'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              15.5,
                              weight: FontWeight.w700,
                              color: AppColors.white,
                            ),
                          ),
                        ),
                        AppSpacing.gapW8,
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: AppColors.white,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardRadius,
        side: AppBorders.side(AppColors.grey100, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('daily-plan-srs-due'),
        onTap: onReviewVocabulary,
        child: Padding(
          padding: AppSpacing.inputPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(
                  'learning.daily.srsDueTitle',
                  args: <String, Object?>{'count': dueWords},
                ),
                style: designHeading(16.5, height: 1.3),
              ),
              AppSpacing.gapH4,
              Text(
                context.tr(
                  'learning.daily.srsSubtitle',
                  args: <String, Object?>{'minutes': estimatedMinutes},
                ),
                style: designText(
                  14,
                  color: AppColors.grey700,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
