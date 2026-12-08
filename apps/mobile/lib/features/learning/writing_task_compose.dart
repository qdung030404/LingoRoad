part of 'writing_task_page.dart';

extension _WritingTaskCompose on _WritingTaskPageState {
  OutlineInputBorder _editorBorder(Color color) => OutlineInputBorder(
    borderRadius: AppRadius.tagRadius,
    borderSide: BorderSide(color: color, width: 1.5),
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
        label: '0 / $min–$max từ',
        textColor: AppColors.grey800,
        pillBg: AppColors.grey50,
        barColor: AppColors.primary500,
        progress: 0.0,
      );
    }
    final rawProgress = (wc / safeMax).clamp(0.0, 1.0);
    if (wc < 20) {
      return (
        label: '$wc / $min–$max từ (cần ≥ 20)',
        textColor: AppColors.warning300,
        pillBg: AppColors.warning0,
        barColor: AppColors.warning200,
        progress: rawProgress < 0.08 ? 0.08 : rawProgress,
      );
    }
    if (wc >= min && wc <= max) {
      return (
        label: '$wc / $min–$max từ',
        textColor: AppColors.primary700,
        pillBg: AppColors.primary25,
        barColor: AppColors.primary500,
        progress: rawProgress,
      );
    }
    if (wc > max) {
      return (
        label: '$wc / $min–$max từ (hơi dài)',
        textColor: AppColors.warning300,
        pillBg: AppColors.warning0,
        barColor: AppColors.warning200,
        progress: 1.0,
      );
    }
    return (
      label: '$wc / $min–$max từ',
      textColor: AppColors.grey800,
      pillBg: AppColors.grey50,
      barColor: AppColors.primary500,
      progress: rawProgress,
    );
  }

  (String label, VoidCallback? action) _resolveCta(int wc, bool isDirty) {
    if (!_isSubmitted && wc < 20) {
      return ('Gửi bài để AI đánh giá', null);
    }
    if (!_isSubmitted) {
      return ('Gửi bài để AI đánh giá', evaluateWithAi);
    }
    if (!isDirty) {
      return ('Xem đánh giá của AI', _viewAiEvaluation);
    }
    return ('Chấm lại bài viết với AI', wc < 20 ? null : evaluateWithAi);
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
        const SizedBox(height: 14),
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
                const SizedBox(height: 10),
                ContextualLookupText.plain(
                  _currentItem.prompt,
                  lessonWords: _currentItem.promptVocabulary,
                  style: designText(
                    isNarrow ? 15 : 15.5,
                    color: AppColors.grey900,
                    height: 1.56,
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(height: 1, color: AppColors.grey50),
                const SizedBox(height: 10),
                Text(
                  'Chạm hoặc nhấn giữ từ tiếng Anh để tra nghĩa',
                  style: designText(
                    12.5,
                    color: AppColors.grey700,
                    height: 1.35,
                  ),
                ),
              ],
            )
          : Padding(
              padding: const EdgeInsets.only(top: 8),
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
      padding: EdgeInsets.all(isNarrow ? 14 : 16),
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
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Đề bài yêu cầu',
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
              const SizedBox(width: 8),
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _promptExpanded ? 'Thu gọn đề' : 'Xem đề',
                            style: designText(
                              13,
                              color: AppColors.primary700,
                              weight: FontWeight.w600,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(width: 2),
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
                message: 'Kéo để đổi chiều cao ô soạn',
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
                    expanded ? 'Thu gọn ô soạn' : 'Mở rộng ô soạn',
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
      padding: EdgeInsets.all(isNarrow ? 14 : 16),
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
                  'Bài viết của bạn',
                  style: designHeading(isNarrow ? 16.5 : 17, height: 1.25),
                ),
                AnimatedContainer(
                  duration: animDuration,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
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
          const SizedBox(height: 10),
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
          const SizedBox(height: 12),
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
                hintText:
                    'Nhập bài viết tiếng Anh của bạn tại đây (tối thiểu 20 từ để AI đánh giá)...',
                hintStyle: designText(
                  15,
                  color: AppColors.grey500,
                  height: 1.5,
                ),
                filled: true,
                fillColor: AppColors.grey50,
                contentPadding: const EdgeInsets.all(16),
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
            const SizedBox(height: 8),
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
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.grey50),
          const SizedBox(height: 10),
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
                    const SizedBox(width: 6),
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
                        label: 'Xem đánh giá trước',
                        icon: Icons.history_edu_rounded,
                        primary: true,
                        onTap: _viewAiEvaluation,
                      ),
                    if (_currentItem.supportsQuickSampleFill)
                      _buildToolChip(
                        key: const Key('fillSampleWritingButton'),
                        label: 'Điền mẫu',
                        icon: Icons.auto_awesome_rounded,
                        primary: true,
                        onTap: _fillSampleDraft,
                      ),
                    _buildToolChip(
                      key: const Key('clearWritingDraftButton'),
                      label: 'Xóa nháp',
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
