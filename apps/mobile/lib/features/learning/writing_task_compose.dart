part of 'writing_task_page.dart';

extension _WritingTaskCompose on _WritingTaskPageState {
  OutlineInputBorder _editorBorder(Color color) => OutlineInputBorder(
    borderRadius: AppRadius.tagRadius,
    borderSide: AppBorders.side(color, width: 1.5),
  );

  ({
    String label,
    Color textColor,
    Color pillBg,
    Color barColor,
    double progress,
  })
  _wordCounterMeta(int wc) {
    final min = _currentItem.minWords;
    final max = _currentItem.maxWords;
    final safeMax = max > 0 ? max : 1;
    if (wc == 0) {
      return (
        label: context.tr(
          'learning.writing.task.wc_normal',
          args: {'count': 0, 'min': min, 'max': max},
        ),
        textColor: AppColors.grey800,
        pillBg: AppColors.grey50,
        barColor: AppColors.primary500,
        progress: 0.0,
      );
    }
    final rawProgress = (wc / safeMax).clamp(0.0, 1.0);
    if (wc < 20) {
      return (
        label: context.tr(
          'learning.writing.task.wc_need_min',
          args: {'count': wc, 'min': min, 'max': max},
        ),
        textColor: AppColors.warning300,
        pillBg: AppColors.warning0,
        barColor: AppColors.warning200,
        progress: rawProgress < 0.08 ? 0.08 : rawProgress,
      );
    }
    if (wc >= min && wc <= max) {
      return (
        label: context.tr(
          'learning.writing.task.wc_normal',
          args: {'count': wc, 'min': min, 'max': max},
        ),
        textColor: AppColors.primary700,
        pillBg: AppColors.primary25,
        barColor: AppColors.primary500,
        progress: rawProgress,
      );
    }
    if (wc > max) {
      return (
        label: context.tr(
          'learning.writing.task.wc_too_long',
          args: {'count': wc, 'min': min, 'max': max},
        ),
        textColor: AppColors.warning300,
        pillBg: AppColors.warning0,
        barColor: AppColors.warning200,
        progress: 1.0,
      );
    }
    return (
      label: context.tr(
        'learning.writing.task.wc_normal',
        args: {'count': wc, 'min': min, 'max': max},
      ),
      textColor: AppColors.grey800,
      pillBg: AppColors.grey50,
      barColor: AppColors.primary500,
      progress: rawProgress,
    );
  }

  (String label, VoidCallback? action) _resolveCta(int wc, bool isDirty) {
    if (!_isSubmitted && wc < 20) {
      return (context.tr('learning.writing.task.cta_submit'), null);
    }
    if (!_isSubmitted) {
      return (context.tr('learning.writing.task.cta_submit'), evaluateWithAi);
    }
    if (!isDirty) {
      return (
        context.tr('learning.writing.task.cta_view_eval'),
        _viewAiEvaluation,
      );
    }
    return (
      context.tr('learning.writing.task.cta_regrade'),
      wc < 20 ? null : evaluateWithAi,
    );
  }


  Widget _buildComposePane({
    required String wcLabel,
    required Color wcColor,
    required Color wcPillBg,
    required Color wcBarColor,
    required double wcProgress,
    required bool isDirty,
    required bool hasError,
    required bool isNarrow,
    required bool disableAnim,
  }) {
    return Column(
      key: const ValueKey('writing-pane-compose'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPromptCard(isNarrow: isNarrow, disableAnim: disableAnim),
        AppSpacing.gapH14,
        _buildComposerCard(
          wcLabel: wcLabel,
          wcColor: wcColor,
          wcPillBg: wcPillBg,
          wcBarColor: wcBarColor,
          wcProgress: wcProgress,
          isDirty: isDirty,
          hasError: hasError,
          isNarrow: isNarrow,
          disableAnim: disableAnim,
        ),
      ],
    );
  }

  Widget _buildPromptCard({
    required bool isNarrow,
    required bool disableAnim,
  }) {
    final animDuration = disableAnim
        ? Duration.zero
        : const Duration(milliseconds: 240);
    final promptBody = SizedBox(
      width: double.infinity,
      child: _promptExpanded
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSpacing.gapH10,
                ContextualLookupText.plain(
                  _currentItem.prompt,
                  lessonWords: _currentItem.promptVocabulary,
                  style: designText(
                    isNarrow ? 15 : 15.5,
                    color: AppColors.grey900,
                    height: 1.56,
                  ),
                ),
                AppSpacing.gapH10,
                const Divider(height: 1, color: AppColors.grey50),
                AppSpacing.gapH10,
                Text(
                  context.tr('learning.writing.task.lookup_tip'),
                  style: designText(
                    12.5,
                    color: AppColors.grey700,
                    height: 1.35,
                  ),
                ),
              ],
            )
          : Padding(
              padding: AppSpacing.top8,
              child: ContextualLookupText.plain(
                _currentItem.prompt,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: designText(
                  13.5,
                  color: AppColors.grey800,
                  height: 1.4,
                ),
              ),
            ),
    );

    return _buildWhiteCard(
      padding: AppSpacing.all(isNarrow ? 14 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: AppColors.primary25,
                        borderRadius: AppRadius.tagRadius,
                      ),
                      child: const Icon(
                        Icons.description_outlined,
                        size: 16,
                        color: AppColors.primary700,
                      ),
                    ),
                    AppSpacing.gapW8,
                    Flexible(
                      child: Text(
                        context.tr('learning.writing.task.prompt_card_title'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: designHeading(
                          isNarrow ? 15 : 15.5,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              AppSpacing.gapW8,
              Material(
                color: AppColors.primary25,
                borderRadius: AppRadius.tagRadius,
                child: InkWell(
                  key: const Key('togglePromptExpand'),
                  onTap: () =>
                      _setState(() => _promptExpanded = !_promptExpanded),
                  borderRadius: AppRadius.tagRadius,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 34),
                    child: Padding(
                      padding: AppSpacing.symmetric(horizontal: 9, vertical: 5),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _promptExpanded
                                ? context.tr(
                                    'learning.writing.task.prompt_collapse',
                                  )
                                : context.tr(
                                    'learning.writing.task.prompt_expand',
                                  ),
                            style: designText(
                              13,
                              color: AppColors.primary700,
                              weight: FontWeight.w600,
                              height: 1.2,
                            ),
                          ),
                          AppSpacing.gapW2,
                          AnimatedRotation(
                            turns: _promptExpanded ? 0.0 : 0.5,
                            duration: animDuration,
                            curve: _springCurve,
                            child: const Icon(
                              Icons.keyboard_arrow_up_rounded,
                              size: 18,
                              color: AppColors.primary700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (disableAnim)
            promptBody
          else
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: _springCurve,
              alignment: Alignment.topLeft,
              child: promptBody,
            ),
        ],
      ),
    );
  }

  void _resizeEditor(double height, double maxHeight) {
    _setState(() => _editorHeight = height.clamp(_minEditorHeight, maxHeight));
  }

  Widget _buildEditorResizeHandle({
    required double height,
    required double defaultHeight,
    required double maxHeight,
  }) {
    final expanded = height > defaultHeight;
    return TextFieldTapRegion(
      child: Semantics(
        onIncrease: height < maxHeight
            ? () => _resizeEditor(height + 48, maxHeight)
            : null,
        onDecrease: height > _minEditorHeight
            ? () => _resizeEditor(height - 48, maxHeight)
            : null,
        child: GestureDetector(
          key: const Key('writingEditorResizeHandle'),
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          dragStartBehavior: DragStartBehavior.down,
          onVerticalDragStart: (_) => _setState(() {
            _editorHeight = height;
            _resizingEditor = true;
          }),
          onVerticalDragUpdate: (details) => _resizeEditor(
            (_editorHeight ?? height) + details.delta.dy,
            maxHeight,
          ),
          onVerticalDragEnd: (_) => _setState(() => _resizingEditor = false),
          onVerticalDragCancel: () => _setState(() => _resizingEditor = false),
          child: MouseRegion(
            cursor: SystemMouseCursors.resizeUpDown,
            child: Center(
              child: Tooltip(
                message: context.tr('learning.writing.task.resize_tooltip'),
                child: TextButton.icon(
                  onPressed: () => _resizeEditor(
                    expanded ? defaultHeight : maxHeight,
                    maxHeight,
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.grey700,
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.drag_handle_rounded, size: 20),
                  label: Text(
                    expanded
                        ? context.tr('learning.writing.task.editor_collapse')
                        : context.tr('learning.writing.task.editor_expand'),
                    style: designText(13, weight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildComposerCard({
    required String wcLabel,
    required Color wcColor,
    required Color wcPillBg,
    required Color wcBarColor,
    required double wcProgress,
    required bool isDirty,
    required bool hasError,
    required bool isNarrow,
    required bool disableAnim,
  }) {
    final animDuration = disableAnim
        ? Duration.zero
        : const Duration(milliseconds: 240);

    final defaultHeight = _promptExpanded ? 228.0 : 320.0;
    final maxHeight = (MediaQuery.sizeOf(context).height - 160)
        .clamp(380.0, 800.0);
    final height = (_editorHeight ?? defaultHeight)
        .clamp(_minEditorHeight, maxHeight);

    return _buildWhiteCard(
      padding: AppSpacing.all(isNarrow ? 14 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text(
                  context.tr('learning.writing.task.your_essay_heading'),
                  style: designHeading(isNarrow ? 16.5 : 17, height: 1.25),
                ),
                AnimatedContainer(
                  duration: animDuration,
                  padding: AppSpacing.badgePadding,
                  decoration: BoxDecoration(
                    color: wcPillBg,
                    borderRadius: AppRadius.pill,
                  ),
                  child: Text(
                    wcLabel,
                    key: const Key('writingWordCounter'),
                    style: designText(
                      13,
                      weight: FontWeight.w600,
                      color: wcColor,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.gapH10,
          ClipRRect(
            borderRadius: AppRadius.pill,
            child: Container(
              height: 4,
              width: double.infinity,
              color: AppColors.grey100,
              alignment: Alignment.centerLeft,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: wcProgress),
                duration: animDuration,
                curve: _springCurve,
                builder: (context, value, _) {
                  return FractionallySizedBox(
                    widthFactor: value.clamp(0.0, 1.0),
                    heightFactor: 1,
                    child: AnimatedContainer(
                      duration: animDuration,
                      decoration: BoxDecoration(
                        color: wcBarColor,
                        borderRadius: AppRadius.pill,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          AppSpacing.gapH12,
          AnimatedContainer(
            duration: _resizingEditor ? Duration.zero : animDuration,
            curve: _springCurve,
            height: height,
            child: TextField(
              key: const Key('writingInput'),
              controller: controller,
              focusNode: _editorFocusNode,
              expands: true,
              maxLines: null,
              textAlignVertical: TextAlignVertical.top,
              onChanged: _onDraftChanged,
              style: designText(
                16,
                color: AppColors.grey900,
                height: 1.55,
              ),
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: context.tr('learning.writing.task.editor_hint'),
                hintStyle: designText(
                  15,
                  color: AppColors.grey500,
                  height: 1.5,
                ),
                filled: true,
                fillColor: AppColors.grey50,
                contentPadding: AppSpacing.allMd,
                border: _editorBorder(
                  hasError ? AppColors.error100 : AppColors.grey200,
                ),
                enabledBorder: _editorBorder(
                  hasError ? AppColors.error100 : AppColors.grey200,
                ),
                focusedBorder: _editorBorder(
                  hasError ? AppColors.error100 : AppColors.primary500,
                ),
                errorBorder: _editorBorder(AppColors.error100),
                focusedErrorBorder: _editorBorder(AppColors.error100),
              ),
            ),
          ),
          _buildEditorResizeHandle(
            height: height,
            defaultHeight: defaultHeight,
            maxHeight: maxHeight,
          ),
          if (_validationError != null) ...[
            AppSpacing.gapH8,
            Text(
              _validationError!,
              style: designText(
                13.5,
                weight: FontWeight.w500,
                color: AppColors.error200,
                height: 1.4,
              ),
            ),
          ],
          AppSpacing.gapH12,
          const Divider(height: 1, color: AppColors.grey50),
          AppSpacing.gapH10,
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary500,
                      ),
                    ),
                    AppSpacing.gapW6,
                    Flexible(
                      child: Text(
                        _autosaveStatus,
                        style: designText(
                          13,
                          color: AppColors.grey700,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (isDirty)
                      _buildToolChip(
                        key: const Key('viewPreviousEvaluationButton'),
                        label: context.tr(
                          'learning.writing.task.view_prev_eval',
                        ),
                        icon: Icons.history_edu_rounded,
                        primary: true,
                        onTap: _viewAiEvaluation,
                      ),
                    if (_currentItem.supportsQuickSampleFill)
                      _buildToolChip(
                        key: const Key('fillSampleWritingButton'),
                        label: context.tr('learning.writing.task.fill_sample'),
                        icon: Icons.auto_awesome_rounded,
                        primary: true,
                        onTap: _fillSampleDraft,
                      ),
                    _buildToolChip(
                      key: const Key('clearWritingDraftButton'),
                      label: context.tr('learning.writing.task.clear_draft'),
                      icon: Icons.delete_outline_rounded,
                      primary: false,
                      onTap: _clearDraft,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

}
