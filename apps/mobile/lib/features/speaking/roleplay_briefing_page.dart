part of 'roleplay_pages.dart';

/// Trang chuẩn bị Nhập vai đồng bộ 100% bố cục, thanh điều hướng tròn, nền
/// chuyển sắc xanh ngọc, khối hành động nổi và Học liệu thu gọn của
/// [ConversationPreparation] (giống trang Chủ đề luyện nói bình thường).
class RoleplayBriefingPage extends StatefulWidget {
  const RoleplayBriefingPage({
    super.key,
    required this.controller,
    required this.scenarioSummary,
  });

  final SpeakingController controller;
  final Json scenarioSummary;

  @override
  State<RoleplayBriefingPage> createState() => _RoleplayBriefingPageState();
}

class _RoleplayBriefingPageState extends State<RoleplayBriefingPage> {
  int _refreshEpoch = 0;

  void _refresh() {
    if (mounted && widget.controller.active) {
      setState(() => _refreshEpoch++);
    }
  }

  Future<void> _openHistory() async {
    if (!widget.controller.active) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'VoiceConversationsPage'),
        builder: (_) => VoiceConversationsPage(
          controller: widget.controller,
          historyOnly: true,
          kind: 'ROLEPLAY',
          historyTitle: context.tr('speaking.roleplay.historyTitle'),
        ),
      ),
    );
    _refresh();
  }

  Future<void> _startRoleplay(Json data) async {
    if (!widget.controller.active) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'VoiceConversationPage'),
        builder: (_) => VoiceConversationPage(
          controller: widget.controller,
          topic: data,
          skipPreparation: true,
        ),
      ),
    );
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final topicId = widget.scenarioSummary['id'] as String;
    final code = widget.scenarioSummary['code']?.toString() ?? '';
    final iconKey = widget.scenarioSummary['iconKey']?.toString();
    final isCustom =
        widget.scenarioSummary['isCustom'] == true ||
        code.startsWith('roleplay-custom-');
    final cefr = widget.scenarioSummary['cefrLevel']?.toString() ?? 'A1';
    return AiTutorScreenPolicy(
      bottomClearance: 120,
      child: ConversationPreparation(
        key: ValueKey('roleplay-prep-$topicId-$_refreshEpoch'),
      controller: widget.controller,
      topicId: topicId,
      pageTitleOverride: context.tr('speaking.roleplay.title'),
      heroBadgeLabel: isCustom
          ? context.tr(
              'speaking.roleplay.customBadge',
              args: <String, Object?>{'cefr': cefr},
            )
          : context.tr(
              'speaking.roleplay.defaultBadge',
              args: <String, Object?>{'cefr': cefr},
            ),
      heroCartoonAsset: roleplayCartoonAsset(code, iconKey: iconKey),
      loadTopic: () => widget.controller.repository.roleplayScenario(topicId),
      onOpenHistory: _openHistory,
      historyButtonKey: const ValueKey('roleplay-briefing-history-button'),
      historyTooltip: context.tr('speaking.roleplay.historyTitle'),
      activities: (data) => _RoleplayActivitiesCard(data: data),
      bottomBarBuilder: (data) => _RoleplayBottomActionSheet(
        controller: widget.controller,
        data: data,
        onStart: () => _startRoleplay(data),
      ),
      ),
    );
  }
}

class _RoleplayActivitiesCard extends StatelessWidget {
  const _RoleplayActivitiesCard({required this.data});

  final Json data;

  @override
  Widget build(BuildContext context) {
    final prep = Map<String, dynamic>.from(
      data['preparation'] as Map? ?? const {},
    );
    final rp = Map<String, dynamic>.from(
      (data['roleplay'] ?? prep['roleplay']) as Map? ?? const {},
    );
    final situationVi = rp['situationVi']?.toString() ?? '';
    final goalVi = rp['goalVi']?.toString() ?? prep['goal']?.toString() ?? '';
    final goalEn = rp['goalEn']?.toString() ?? '';
    final tasks = speakingItems(rp['tasks']);
    final completedIds = <String>{
      for (final id in (data['completedTaskIds'] as List? ?? const []))
        id.toString(),
    };

    return Container(
      padding: AppSpacing.all14,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
        boxShadow: AppShadows.cardElevated,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (situationVi.isNotEmpty || goalVi.isNotEmpty) ...[
            FigmaCard(
              padding: AppSpacing.all14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (situationVi.isNotEmpty) ...[
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: AppColors.primary25,
                            borderRadius: AppRadius.smRadius,
                          ),
                          child: const Icon(
                            Icons.auto_stories_outlined,
                            size: 18,
                            color: AppColors.primary700,
                          ),
                        ),
                        AppSpacing.gapW10,
                        Text(
                          context.tr('speaking.roleplay.situation'),
                          style: designHeading(16),
                        ),
                      ],
                    ),
                    AppSpacing.gapH10,
                    Text(
                      situationVi,
                      style: designText(
                        14.5,
                        color: AppColors.grey800,
                        height: 1.48,
                      ),
                    ),
                  ],
                  if (goalVi.isNotEmpty) ...[
                    if (situationVi.isNotEmpty) ...[
                      AppSpacing.gapH12,
                      const Divider(height: 1, color: AppColors.grey100),
                      AppSpacing.gapH12,
                    ],
                    Text(
                      context.tr('speaking.roleplay.goal'),
                      style: designText(
                        12.5,
                        weight: FontWeight.w700,
                        color: AppColors.primary700,
                      ),
                    ),
                    AppSpacing.gapH4,
                    Text(
                      goalVi,
                      style: designText(
                        15,
                        weight: FontWeight.w600,
                        color: AppColors.grey900,
                        height: 1.38,
                      ),
                    ),
                    if (goalEn.isNotEmpty) ...[
                      AppSpacing.gapH2,
                      Text(
                        goalEn,
                        style: designText(
                          13.5,
                          color: AppColors.grey700,
                          height: 1.38,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            if (tasks.isNotEmpty) AppSpacing.gapH10,
          ],
          if (tasks.isNotEmpty)
            FigmaCard(
              padding: AppSpacing.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: AppSpacing.fromLTRB(
                      AppSpacing.s14,
                      AppSpacing.s12,
                      AppSpacing.s14,
                      AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: AppColors.primary25,
                            borderRadius: AppRadius.smRadius,
                          ),
                          child: const Icon(
                            Icons.task_alt_rounded,
                            size: 18,
                            color: AppColors.primary700,
                          ),
                        ),
                        AppSpacing.gapW10,
                        Expanded(
                          child: Text(
                            context.tr('speaking.roleplay.tasks'),
                            style: designHeading(16),
                          ),
                        ),
                        Container(
                          padding: AppSpacing.symmetric(
                            horizontal: AppSpacing.s9,
                            vertical: AppSpacing.s3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary25,
                            borderRadius: AppRadius.pill,
                          ),
                          child: Text(
                            '${completedIds.length}/${tasks.length}',
                            style: designText(
                              12,
                              weight: FontWeight.w700,
                              color: AppColors.primary700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.grey100),
                  for (var i = 0; i < tasks.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, color: AppColors.grey100),
                    RoleplayTaskTile(
                      task: tasks[i],
                      completed: completedIds.contains(
                        tasks[i]['id']?.toString(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _RoleplayBottomActionSheet extends StatelessWidget {
  const _RoleplayBottomActionSheet({
    required this.controller,
    required this.data,
    required this.onStart,
  });

  final SpeakingController controller;
  final Json data;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final canCall =
          data['enabled'] == true &&
          controller.active &&
          !controller.busy &&
          !controller.processing &&
          !controller.recording;
      final helperText = controller.processing
          ? context.tr('speaking.roleplay.gradingInProgress')
          : data['enabled'] == true
          ? context.tr('speaking.roleplay.aiOpensFirst')
          : context.tr('speaking.roleplay.pausedNotice');
      return Container(
        key: const ValueKey('roleplay-bottom-action-sheet'),
        width: double.infinity,
        padding: AppSpacing.fromLTRB(
          AppSpacing.md,
          AppSpacing.s12,
          AppSpacing.md,
          AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: AppRadius.topLg,
          border: const Border(top: AppBorders.subtleSide),
          boxShadow: [
            AppShadows.box(
              color: AppColors.emeraldShadow07,
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  helperText,
                  style: designText(12, color: AppColors.grey800),
                  textAlign: TextAlign.center,
                ),
                AppSpacing.gapH10,
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('roleplay-start-button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.grey900,
                      foregroundColor: AppColors.white,
                      minimumSize: const Size.fromHeight(52),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.cardRadius,
                      ),
                      padding: AppSpacing.inputPadding,
                    ),
                    onPressed: canCall ? onStart : null,
                    icon: const Icon(Icons.mic_rounded),
                    label: Text(context.tr('speaking.roleplay.startRoleplay')),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class RoleplayTaskTile extends StatelessWidget {
  const RoleplayTaskTile({
    super.key,
    required this.task,
    required this.completed,
  });

  final Json task;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final titleVi = task['titleVi']?.toString() ?? '';
    final titleEn = task['titleEn']?.toString() ?? '';
    return Padding(
      padding: AppSpacing.cardCompactSymPadding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            margin: AppSpacing.top2,
            decoration: BoxDecoration(
              color: completed ? AppColors.primary500 : AppColors.grey100,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.check_rounded,
              size: 15,
              color: completed ? AppColors.white : AppColors.grey700,
            ),
          ),
          AppSpacing.gapW12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titleVi,
                  style: designText(
                    14.5,
                    weight: FontWeight.w600,
                    color: AppColors.grey900,
                    height: 1.38,
                  ),
                ),
                if (titleEn.isNotEmpty) ...[
                  AppSpacing.gapH3,
                  Text(
                    titleEn,
                    style: designText(
                      13,
                      color: AppColors.grey700,
                      height: 1.38,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

