part of 'roleplay_pages.dart';

Future<void> showRoleplaySupportSheet(
  BuildContext context, {
  required SpeakingController controller,
  required String title,
  required Json preparation,
  Json roleplay = const {},
  List<dynamic> questions = const [],
  Future<Json> Function()? loadTopicFallback,
  bool lookupEnabled = true,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppColors.grey25,
  shape: const RoundedRectangleBorder(
    borderRadius: AppRadius.topLg,
  ),
  builder: (sheetContext) {
    final fallbackFuture = preparation.isEmpty && loadTopicFallback != null
        ? loadTopicFallback().catchError((Object _) => const <String, dynamic>{})
        : null;
    return LookupScope(
      enabled: lookupEnabled,
      defaultSource: 'speaking',
      vocabulary: controller.vocabulary,
      child: DraggableScrollableSheet(
        initialChildSize: 0.74,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollController) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: AppSpacing.fromLTRB(
                AppSpacing.md,
                AppSpacing.s12,
                AppSpacing.sm,
                AppSpacing.s10,
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: AppColors.primary25,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.headset_mic_outlined,
                      size: 18,
                      color: AppColors.primary700,
                    ),
                  ),
                  AppSpacing.gapW10,
                  Expanded(
                    child: Text(
                      context.tr(
                        'speaking.roleplay.supportTitle',
                        args: <String, Object?>{'title': title},
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: designHeading(17),
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('common.actions.close'),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.grey100),
            Expanded(
              child: fallbackFuture == null
                  ? ListView(
                      controller: scrollController,
                      padding: AppSpacing.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.md,
                        AppSpacing.md,
                        AppSpacing.lg,
                      ),
                      children: [
                        ConversationStudyMaterials(
                          controller: controller,
                          preparation: preparation,
                          questions: questions,
                          collapsible: true,
                          situationVi: roleplay['situationVi']?.toString(),
                          goalVi:
                              roleplay['goalVi']?.toString() ??
                              preparation['goal']?.toString(),
                          goalEn: roleplay['goalEn']?.toString(),
                        ),
                      ],
                    )
                  : FutureBuilder<Json>(
                      future: fallbackFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary600,
                            ),
                          );
                        }
                        final loaded = snapshot.data ?? const {};
                        final loadedPrep = Map<String, dynamic>.from(
                          loaded['preparation'] as Map? ?? preparation,
                        );
                        final loadedQuestions = questions.isNotEmpty
                            ? questions
                            : (loaded['hints'] as List? ?? const []);
                        return ListView(
                          controller: scrollController,
                          padding: AppSpacing.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.lg,
                          ),
                          children: [
                            ConversationStudyMaterials(
                              controller: controller,
                              preparation: loadedPrep,
                              questions: loadedQuestions,
                              collapsible: true,
                              situationVi: roleplay['situationVi']?.toString(),
                              goalVi:
                                  roleplay['goalVi']?.toString() ??
                                  loadedPrep['goal']?.toString(),
                              goalEn: roleplay['goalEn']?.toString(),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  },
);

Future<void> showRoleplayTasksSheet(
  BuildContext context, {
  required List<Json> tasks,
  required ValueListenable<Set<String>> completedTasks,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppColors.grey25,
  shape: const RoundedRectangleBorder(
    borderRadius: AppRadius.topLg,
  ),
  builder: (sheetContext) => ValueListenableBuilder<Set<String>>(
    valueListenable: completedTasks,
    builder: (context, completedIds, _) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.82,
      ),
      child: Padding(
        padding: AppSpacing.fromLTRB(
          AppSpacing.md,
          AppSpacing.s12,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.task_alt_rounded,
                  size: 20,
                  color: AppColors.primary700,
                ),
                AppSpacing.gapW8,
                Expanded(
                  child: Text(
                    context.tr(
                      'speaking.roleplay.callTasksTitle',
                      args: <String, Object?>{
                        'done': completedIds.length,
                        'total': tasks.length,
                      },
                    ),
                    style: designHeading(17),
                  ),
                ),
                IconButton(
                  tooltip: context.tr('common.actions.close'),
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            AppSpacing.gapH8,
            Flexible(
              child: SingleChildScrollView(
                child: FigmaCard(
                  padding: AppSpacing.zero,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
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
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);

List<({String label, String prompt, String cefr})>
get _kCustomRoleplayPresets => [
  (
    label: AppLocalizations.current.tr(
      'speaking.roleplay.presets.frontendLabel',
    ),
    prompt: AppLocalizations.current.tr(
      'speaking.roleplay.presets.frontendPrompt',
    ),
    cefr: 'B2',
  ),
  (
    label: AppLocalizations.current.tr(
      'speaking.roleplay.presets.japaneseLabel',
    ),
    prompt: AppLocalizations.current.tr(
      'speaking.roleplay.presets.japanesePrompt',
    ),
    cefr: 'A2',
  ),
  (
    label: AppLocalizations.current.tr(
      'speaking.roleplay.presets.exchangeLabel',
    ),
    prompt: AppLocalizations.current.tr(
      'speaking.roleplay.presets.exchangePrompt',
    ),
    cefr: 'B1',
  ),
  (
    label: AppLocalizations.current.tr(
      'speaking.roleplay.presets.budgetLabel',
    ),
    prompt: AppLocalizations.current.tr(
      'speaking.roleplay.presets.budgetPrompt',
    ),
    cefr: 'C1',
  ),
];

Future<Json?> showCustomRoleplayCreatorSheet(
  BuildContext context, {
  required SpeakingController controller,
}) => showModalBottomSheet<Json>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppColors.grey25,
  shape: const RoundedRectangleBorder(
    borderRadius: AppRadius.topXl,
  ),
  builder: (sheetContext) =>
      _CustomRoleplayCreatorSheet(controller: controller),
);

class _CustomRoleplayCreatorSheet extends StatefulWidget {
  const _CustomRoleplayCreatorSheet({required this.controller});

  final SpeakingController controller;

  @override
  State<_CustomRoleplayCreatorSheet> createState() =>
      _CustomRoleplayCreatorSheetState();
}

class _CustomRoleplayCreatorSheetState
    extends State<_CustomRoleplayCreatorSheet> {
  final TextEditingController _promptController = TextEditingController();
  final TextEditingController _learnerController = TextEditingController();
  final TextEditingController _aiController = TextEditingController();
  String _cefr = 'B1';
  String _voice = 'ava';
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _promptController.dispose();
    _learnerController.dispose();
    _aiController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _promptController.text.trim();
    if (text.length < 5) {
      setState(
        () => _error = context.tr('speaking.roleplay.promptTooShort'),
      );
      return;
    }
    if (_submitting || !widget.controller.active) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final created = await widget.controller.repository.createCustomRoleplay(
        prompt: text,
        learnerRole: _learnerController.text.trim(),
        aiRole: _aiController.text.trim(),
        cefrLevel: _cefr,
        defaultVoice: _voice,
      );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } catch (failure) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = failure is ApiFailure
            ? failure.message
            : context.tr('speaking.roleplay.createError');
      });
    }
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: designText(13.5, color: AppColors.grey600, height: 1.4),
    filled: true,
    fillColor: AppColors.grey0,
    contentPadding: AppSpacing.cardCompactSymPadding,
    border: const OutlineInputBorder(
      borderRadius: AppRadius.mdRadius,
      borderSide: AppBorders.outlineSide,
    ),
    enabledBorder: const OutlineInputBorder(
      borderRadius: AppRadius.mdRadius,
      borderSide: AppBorders.outlineSide,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: AppRadius.mdRadius,
      borderSide: AppBorders.side(AppColors.primary500, width: 1.5),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final keyboardBottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: AppSpacing.only(bottom: keyboardBottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: AppSpacing.fromLTRB(
                AppSpacing.md,
                AppSpacing.s12,
                AppSpacing.sm,
                AppSpacing.s10,
              ),
              child: Row(
                children: [
                  Image.asset(
                    'assets/illustrations/roleplay-custom.png',
                    width: 36,
                    height: 36,
                    fit: BoxFit.contain,
                    cacheWidth: 128,
                  ),
                  AppSpacing.gapW10,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('speaking.roleplay.creatorTitle'),
                          style: designHeading(17),
                        ),
                        Text(
                          context.tr('speaking.roleplay.creatorSubtitle'),
                          style: designText(12, color: AppColors.grey700),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('common.actions.close'),
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.grey100),
            Flexible(
              child: SingleChildScrollView(
                padding: AppSpacing.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.s14,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('speaking.roleplay.quickPresets'),
                      style: designText(
                        13,
                        weight: FontWeight.w700,
                        color: AppColors.grey800,
                      ),
                    ),
                    AppSpacing.gapH8,
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final preset in _kCustomRoleplayPresets)
                          ActionChip(
                            backgroundColor: AppColors.grey0,
                            side: AppBorders.outlineSide,
                            label: Text(
                              preset.label,
                              style: designText(
                                12.5,
                                weight: FontWeight.w600,
                                color: AppColors.grey800,
                              ),
                            ),
                            onPressed: _submitting
                                ? null
                                : () => setState(() {
                                    _promptController.text = preset.prompt;
                                    _cefr = preset.cefr;
                                    _error = null;
                                  }),
                          ),
                      ],
                    ),
                    AppSpacing.gapH14,
                    Text(
                      context.tr('speaking.roleplay.promptLabelRequired'),
                      style: designText(
                        13.5,
                        weight: FontWeight.w700,
                        color: AppColors.grey900,
                      ),
                    ),
                    AppSpacing.gapH6,
                    TextField(
                      key: const ValueKey('custom-roleplay-prompt-input'),
                      controller: _promptController,
                      enabled: !_submitting,
                      minLines: 2,
                      maxLines: 4,
                      maxLength: 400,
                      style: designText(14.5, color: AppColors.grey900),
                      decoration: _inputDecoration(
                        context.tr('speaking.roleplay.promptHint'),
                      ),
                    ),
                    AppSpacing.gapH8,
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('speaking.roleplay.learnerRoleLabel'),
                                style: designText(
                                  12.5,
                                  weight: FontWeight.w600,
                                  color: AppColors.grey800,
                                ),
                              ),
                              AppSpacing.gapH6,
                              TextField(
                                key: const ValueKey(
                                  'custom-roleplay-learner-input',
                                ),
                                controller: _learnerController,
                                enabled: !_submitting,
                                style: designText(14, color: AppColors.grey900),
                                decoration: _inputDecoration(
                                  context.tr(
                                    'speaking.roleplay.learnerRoleHint',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        AppSpacing.gapW10,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('speaking.roleplay.aiRoleLabel'),
                                style: designText(
                                  12.5,
                                  weight: FontWeight.w600,
                                  color: AppColors.grey800,
                                ),
                              ),
                              AppSpacing.gapH6,
                              TextField(
                                key: const ValueKey('custom-roleplay-ai-input'),
                                controller: _aiController,
                                enabled: !_submitting,
                                style: designText(14, color: AppColors.grey900),
                                decoration: _inputDecoration(
                                  context.tr('speaking.roleplay.aiRoleHint'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    AppSpacing.gapH14,
                    Text(
                      context.tr('speaking.roleplay.cefrLabel'),
                      style: designText(
                        13.5,
                        weight: FontWeight.w700,
                        color: AppColors.grey900,
                      ),
                    ),
                    AppSpacing.gapH8,
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final lvl in kRoleplayCefrLevels)
                          ChoiceChip(
                            key: ValueKey('custom-roleplay-cefr-$lvl'),
                            label: Text(lvl),
                            selected: _cefr == lvl,
                            selectedColor: AppColors.primary700,
                            backgroundColor: AppColors.grey0,
                            checkmarkColor: AppColors.white,
                            side: AppBorders.side(
                              _cefr == lvl
                                  ? AppColors.primary700
                                  : AppColors.grey200,
                            ),
                            labelStyle: designText(
                              13,
                              weight: FontWeight.w700,
                              color: _cefr == lvl
                                  ? AppColors.white
                                  : AppColors.grey800,
                            ),
                            onSelected: _submitting
                                ? null
                                : (_) => setState(() => _cefr = lvl),
                          ),
                      ],
                    ),
                    AppSpacing.gapH14,
                    Text(
                      context.tr('speaking.roleplay.aiVoiceLabel'),
                      style: designText(
                        13.5,
                        weight: FontWeight.w700,
                        color: AppColors.grey900,
                      ),
                    ),
                    AppSpacing.gapH8,
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: SizedBox(
                              width: double.infinity,
                              child: Text(
                                context.tr('speaking.roleplay.voiceAva'),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            selected: _voice == 'ava',
                            selectedColor: AppColors.primary25,
                            backgroundColor: AppColors.grey0,
                            checkmarkColor: AppColors.primary700,
                            side: AppBorders.side(
                              _voice == 'ava'
                                  ? AppColors.primary500
                                  : AppColors.grey200,
                            ),
                            labelStyle: designText(
                              13.5,
                              weight: FontWeight.w600,
                              color: _voice == 'ava'
                                  ? AppColors.primary700
                                  : AppColors.grey800,
                            ),
                            onSelected: _submitting
                                ? null
                                : (_) => setState(() => _voice = 'ava'),
                          ),
                        ),
                        AppSpacing.gapW10,
                        Expanded(
                          child: ChoiceChip(
                            label: SizedBox(
                              width: double.infinity,
                              child: Text(
                                context.tr('speaking.roleplay.voiceBrian'),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            selected: _voice == 'brian',
                            selectedColor: AppColors.primary25,
                            backgroundColor: AppColors.grey0,
                            checkmarkColor: AppColors.primary700,
                            side: AppBorders.side(
                              _voice == 'brian'
                                  ? AppColors.primary500
                                  : AppColors.grey200,
                            ),
                            labelStyle: designText(
                              13.5,
                              weight: FontWeight.w600,
                              color: _voice == 'brian'
                                  ? AppColors.primary700
                                  : AppColors.grey800,
                            ),
                            onSelected: _submitting
                                ? null
                                : (_) => setState(() => _voice = 'brian'),
                          ),
                        ),
                      ],
                    ),
                    if (_error != null) ...[
                      AppSpacing.gapH12,
                      Text(
                        _error!,
                        style: designText(
                          13,
                          weight: FontWeight.w500,
                          color: AppColors.error200,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              padding: AppSpacing.fromLTRB(
                AppSpacing.md,
                AppSpacing.s12,
                AppSpacing.md,
                AppSpacing.md,
              ),
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(top: AppBorders.subtleSide),
              ),
              child: FilledButton.icon(
                key: const ValueKey('custom-roleplay-submit-button'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.grey900,
                  foregroundColor: AppColors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.cardRadius,
                  ),
                ),
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? SizedBox(
                        width: AppSpacing.s18,
                        height: AppSpacing.s18,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.white,
                        ),
                      )
                    : const Icon(Icons.auto_awesome_rounded, size: 19),
                label: Text(
                  _submitting
                      ? context.tr('speaking.roleplay.submitting')
                      : context.tr('speaking.roleplay.createWithAi'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
