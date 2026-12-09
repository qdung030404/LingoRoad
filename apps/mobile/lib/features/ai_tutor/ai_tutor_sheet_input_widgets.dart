part of 'ai_tutor_sheet_widgets.dart';

class AiTutorTypingIndicator extends StatefulWidget {
  const AiTutorTypingIndicator({super.key, this.label, this.secondaryLabel});
  final String? label;
  final String? secondaryLabel;

  @override
  State<AiTutorTypingIndicator> createState() => _AiTutorTypingIndicatorState();
}

class _AiTutorTypingIndicatorState extends State<AiTutorTypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;
  Timer? _stepTimer;
  bool _isSecondStep = false;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _stepTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) setState(() => _isSecondStep = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      if (_waveController.isAnimating) _waveController.stop();
    } else if (!_waveController.isAnimating) {
      _waveController.repeat();
    }
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final statusText = _isSecondStep
        ? (widget.secondaryLabel ??
              context.tr('ai_tutor.input.typingSecondary'))
        : (widget.label ?? context.tr('ai_tutor.input.typingPrimary'));

    return Container(
      margin: AppSpacing.bottom16,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const AiTutorBrandAvatar(size: 30),
          AppSpacing.gapW10,
          Flexible(
            child: Container(
              padding: AppSpacing.symmetric(
                horizontal: AppSpacing.s14,
                vertical: AppSpacing.s11,
              ),
              decoration: BoxDecoration(
                color: AppColors.grey0,
                borderRadius: AppRadius.cardRadius,
                border: AppBorders.subtle,
                boxShadow: AppShadows.level1,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _waveController,
                    builder: (context, _) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(3, (index) {
                        final phase =
                            (_waveController.value * 2 * math.pi) -
                            (index * 0.9);
                        final dy = reduceMotion
                            ? 0.0
                            : -2.6 * math.max(0.0, math.sin(phase));
                        final opacity = reduceMotion
                            ? 0.85
                            : (0.45 + 0.55 * (0.5 + 0.5 * math.sin(phase)))
                                  .clamp(0.35, 1.0);
                        return Padding(
                          padding: AppSpacing.only(
                            right: index < 2 ? AppSpacing.xs : 0,
                          ),
                          child: Transform.translate(
                            offset: Offset(0, dy),
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: AppColors.primary600.withValues(
                                  alpha: opacity,
                                ),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  AppSpacing.gapW10,
                  Flexible(
                    child: AnimatedSwitcher(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: Text(
                        statusText,
                        key: ValueKey(statusText),
                        style: designText(
                          13,
                          weight: FontWeight.w500,
                          color: AppColors.grey700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AiTutorChatInputBar extends StatelessWidget {
  const AiTutorChatInputBar({
    super.key,
    required this.controller,
    required this.isSending,
    required this.onSend,
    this.maxLength = AiTutorController.maxInputChars,
    this.hint,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;
  final int maxLength;
  final String? hint;

  static const OutlineInputBorder _enabledBorder = OutlineInputBorder(
    borderRadius: AppRadius.dialogRadius,
    borderSide: AppBorders.outlineSide,
  );

  static final OutlineInputBorder _focusedBorder = OutlineInputBorder(
    borderRadius: AppRadius.dialogRadius,
    borderSide: AppBorders.side(AppColors.primary500, width: 1.5),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.s10,
      ),
      decoration: BoxDecoration(
        color: AppColors.grey0,
        border: Border(top: AppBorders.subtleSide),
      ),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          final charCount = value.text.length;
          final isActive = !isSending && value.text.trim().isNotEmpty;
          final counterColor = charCount >= maxLength
              ? AppColors.error200
              : (charCount >= 460 ? AppColors.warning300 : AppColors.grey600);

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      maxLength: maxLength,
                      maxLines: 4,
                      minLines: 1,
                      style: designText(14, color: AppColors.grey900, height: 1.4),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSend(),
                      decoration: InputDecoration(
                        hintText: hint ?? context.tr('ai_tutor.input.hint'),
                        hintStyle: designText(14, color: AppColors.grey500),
                        counterText: '',
                        isDense: true,
                        filled: true,
                        fillColor: AppColors.grey25,
                        contentPadding: AppSpacing.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.s12,
                        ),
                        border: _enabledBorder,
                        enabledBorder: _enabledBorder,
                        focusedBorder: _focusedBorder,
                      ),
                    ),
                  ),
                  AppSpacing.gapW8,
                  AnimatedScale(
                    scale: isActive ? 1.0 : 0.94,
                    duration: (MediaQuery.maybeDisableAnimationsOf(context) ??
                            false)
                        ? Duration.zero
                        : const Duration(milliseconds: 160),
                    curve: Curves.easeOutBack,
                    child: SizedBox(
                      width: AppSpacing.s22 + AppSpacing.s20,
                      height: AppSpacing.s22 + AppSpacing.s20,
                      child: IconButton(
                        key: const Key('aiTutorSendButton'),
                        tooltip: context.tr('ai_tutor.input.sendTooltip'),
                        onPressed: isSending ? null : onSend,
                        style: IconButton.styleFrom(
                          backgroundColor: isActive
                              ? AppColors.grey900
                              : AppColors.grey100,
                          foregroundColor: isActive
                              ? AppColors.grey0
                              : AppColors.grey500,
                          disabledBackgroundColor: AppColors.grey100,
                          disabledForegroundColor: AppColors.grey500,
                          elevation: 0,
                          padding: AppSpacing.zero,
                          shape: const CircleBorder(),
                          animationDuration: const Duration(milliseconds: 180),
                        ),
                        icon: const Icon(Icons.send_rounded, size: 19),
                      ),
                    ),
                  ),
                ],
              ),
              if (charCount >= 350)
                Padding(
                  padding: AppSpacing.only(
                    top: AppSpacing.xs,
                    right: AppSpacing.s52,
                  ),
                  child: Text(
                    '$charCount/$maxLength',
                    key: const Key('aiTutorCharCounter'),
                    style: designText(
                      11.5,
                      weight: FontWeight.w600,
                      color: counterColor,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
