part of 'writing_task_page.dart';

extension _WritingTaskGuide on _WritingTaskPageState {
  Widget _buildGuidePane({
    required List<String> ep,
    required List<String> tg,
    required bool isNarrow,
    required bool disableAnim,
  }) {
    return Column(
      key: const ValueKey('writing-pane-guide'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ep.isNotEmpty) ...[
          _buildWhiteCard(
            padding: EdgeInsets.all(isNarrow ? 14 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.primary25,
                        borderRadius: BorderRadius.all(Radius.circular(10)),
                      ),
                      child: const Icon(
                        Icons.fact_check_outlined,
                        size: 18,
                        color: AppColors.primary700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Ý chính cần có trong bài',
                        style: designHeading(
                          isNarrow ? 16 : 17,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Chạm để đánh dấu các ý bạn đã triển khai trong bài.',
                  style: designText(
                    13.5,
                    color: AppColors.grey800,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                for (var i = 0; i < ep.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AppColors.grey50),
                  _buildExpectedPointRow(
                    ep[i],
                    i,
                    disableAnim: disableAnim,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (tg.isNotEmpty) ...[
          _buildWhiteCard(
            padding: EdgeInsets.all(isNarrow ? 14 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.primary25,
                        borderRadius: BorderRadius.all(Radius.circular(10)),
                      ),
                      child: const Icon(
                        Icons.auto_fix_high_rounded,
                        size: 18,
                        color: AppColors.primary700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Ngữ pháp mục tiêu',
                        style: designHeading(
                          isNarrow ? 16 : 17,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Vận dụng tự nhiên các mẫu câu dưới đây để ghi điểm ngữ pháp (chạm hoặc nhấn giữ từ tiếng Anh để tra nghĩa).',
                  style: designText(
                    13.5,
                    color: AppColors.grey800,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < tg.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  WritingGrammarFormulaCard(
                    key: ValueKey('targetGrammarCard_$i'),
                    rawGrammarPoint: tg[i],
                    indexNumber: i + 1,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildExpectedPointRow(
    String point,
    int index, {
    required bool disableAnim,
  }) {
    final checked = _checkedPoints.contains(point);
    return Semantics(
      toggled: checked,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('expectedPoint_$index'),
          onTap: () {
            _setState(() {
              if (checked) {
                _checkedPoints.remove(point);
              } else {
                _checkedPoints.add(point);
              }
            });
          },
          borderRadius: AppRadius.tagRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey('ep-check-$index-$checked'),
                      tween: Tween<double>(
                        begin: checked && !disableAnim ? 0.72 : 1.0,
                        end: 1.0,
                      ),
                      duration: disableAnim
                          ? Duration.zero
                          : const Duration(milliseconds: 280),
                      curve: Curves.elasticOut,
                      builder: (context, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: AnimatedContainer(
                        duration: disableAnim
                            ? Duration.zero
                            : const Duration(milliseconds: 180),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: checked
                              ? AppColors.primary600
                              : AppColors.grey0,
                          border: Border.all(
                            color: checked
                                ? AppColors.primary600
                                : AppColors.grey300,
                            width: 1.6,
                          ),
                        ),
                        child: checked
                            ? const Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: AppColors.grey0,
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      point,
                      style: designText(
                        15,
                        weight: checked ? FontWeight.w600 : FontWeight.w500,
                        color: checked
                            ? AppColors.primary800
                            : AppColors.grey900,
                        height: 1.42,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToolChip({
    required Key key,
    required String label,
    required IconData icon,
    required bool primary,
    required VoidCallback onTap,
  }) {
    final bg = primary ? AppColors.primary25 : AppColors.grey0;
    final border = primary ? AppColors.primary200 : AppColors.grey200;
    final fg = primary ? AppColors.primary700 : AppColors.grey800;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.tagRadius,
        side: BorderSide(color: border),
      ),
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: AppRadius.tagRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 34),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: designText(
                    13,
                    weight: FontWeight.w600,
                    color: fg,
                    height: 1.2,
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
