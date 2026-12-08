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
        ? (widget.secondaryLabel ?? 'Đang soạn lời giải theo trình độ của bạn…')
        : (widget.label ?? 'LingoRoad đang phân tích câu hỏi…');

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const AiTutorBrandAvatar(size: 30),
          const SizedBox(width: 10),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: AppColors.grey0,
                borderRadius: AppRadius.cardRadius,
                border: Border.all(color: AppColors.grey100),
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
                          padding: EdgeInsets.only(right: index < 2 ? 4 : 0),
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
                  const SizedBox(width: 10),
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

  static final OutlineInputBorder _enabledBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(24),
    borderSide: const BorderSide(color: AppColors.grey200),
  );

  static final OutlineInputBorder _focusedBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(24),
    borderSide: const BorderSide(color: AppColors.primary500, width: 1.5),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 10, AppSpacing.md, 10),
      decoration: const BoxDecoration(
        color: AppColors.grey0,
        border: Border(top: BorderSide(color: AppColors.grey100)),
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
                        hintText: hint ?? 'Hỏi từ vựng, ngữ pháp hoặc ôn bài…',
                        hintStyle: designText(14, color: AppColors.grey500),
                        counterText: '',
                        isDense: true,
                        filled: true,
                        fillColor: AppColors.grey25,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: _enabledBorder,
                        enabledBorder: _enabledBorder,
                        focusedBorder: _focusedBorder,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedScale(
                    scale: isActive ? 1.0 : 0.94,
                    duration: (MediaQuery.maybeDisableAnimationsOf(context) ??
                            false)
                        ? Duration.zero
                        : const Duration(milliseconds: 160),
                    curve: Curves.easeOutBack,
                    child: SizedBox(
                      width: 42,
                      height: 42,
                      child: IconButton(
                        key: const Key('aiTutorSendButton'),
                        tooltip: 'Gửi cho LingoRoad',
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
                          padding: EdgeInsets.zero,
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
                  padding: const EdgeInsets.only(top: 4, right: 52),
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
