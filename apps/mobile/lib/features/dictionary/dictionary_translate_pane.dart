import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/figma_widgets.dart';
import 'dictionary_translate_widgets.dart';
import 'offline_dictionary_controller.dart';
import 'offline_dictionary_models.dart';
import 'offline_sentence_translator.dart';
part 'dictionary_translate_actions.dart';

class DictionaryTranslatePane extends StatefulWidget {
  const DictionaryTranslatePane({
    super.key,
    required this.controller,
    required this.initialText,
    required this.initialDirection,
    required this.speakingText,
    required this.onSpeak,
    required this.onOpenWordDetail,
    this.onAskAiUpgrade,
  });

  final OfflineDictionaryController controller;
  final String initialText;
  final DictionaryDirection initialDirection;
  final String? speakingText;
  final Future<void> Function(String text) onSpeak;
  final ValueChanged<String> onOpenWordDetail;
  final ValueChanged<SentenceTranslationResult>? onAskAiUpgrade;

  @override
  State<DictionaryTranslatePane> createState() =>
      _DictionaryTranslatePaneState();
}

class _DictionaryTranslatePaneState extends State<DictionaryTranslatePane> {
  void _setState(VoidCallback fn) => setState(fn);
  late final TextEditingController _inputController = TextEditingController(
    text: widget.initialText,
  );
  final FocusNode _inputFocus = FocusNode();
  late DictionaryDirection _direction = widget.initialDirection;

  SentenceTranslationResult? _result;
  List<String> _lookupKeywords = const <String>[];
  bool _translating = false;
  bool _inputFocused = false;
  double _swapTurns = 0.0;
  String? _error;
  bool _copied = false;
  Timer? _copyTimer;
  int _epoch = 0;

  @override
  void initState() {
    super.initState();
    _inputFocus.addListener(_handleFocusChange);
    if (widget.initialText.trim().isNotEmpty &&
        widget.controller.sentenceModelReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_translate());
      });
    }
  }

  void _handleFocusChange() {
    if (!mounted) return;
    if (_inputFocused != _inputFocus.hasFocus) {
      setState(() => _inputFocused = _inputFocus.hasFocus);
    }
  }

  @override
  void didUpdateWidget(covariant DictionaryTranslatePane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialText != widget.initialText &&
        widget.initialText.trim().isNotEmpty &&
        _inputController.text.trim() != widget.initialText.trim()) {
      _inputController.text = widget.initialText.trim();
      if (widget.controller.sentenceModelReady) {
        unawaited(_translate());
      }
    }
  }

  @override
  void dispose() {
    _copyTimer?.cancel();
    _inputFocus.removeListener(_handleFocusChange);
    _inputFocus.dispose();
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final animDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 240);
    final fastDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    final rawText = _inputController.text;
    final trimmed = rawText.trim();
    final hasText = trimmed.isNotEmpty;
    final liveDir = detectSentenceDirection(trimmed, requested: _direction);
    final activeDir = _direction == DictionaryDirection.auto
        ? (hasText
              ? liveDir
              : (_result?.resolvedDirection ?? DictionaryDirection.enToVi))
        : _direction;
    final fromLabel = _direction == DictionaryDirection.auto
        ? (activeDir == DictionaryDirection.viToEn
              ? context.tr('dictionary.translate.autoVi')
              : context.tr('dictionary.translate.autoEn'))
        : (activeDir == DictionaryDirection.viToEn
              ? context.tr('dictionary.translate.langVi')
              : context.tr('dictionary.translate.langEn'));
    final toLabel = activeDir == DictionaryDirection.viToEn
        ? context.tr('dictionary.translate.langEn')
        : context.tr('dictionary.translate.langVi');

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        return ListView(
          padding: AppSpacing.fromLTRB(
            AppSpacing.md,
            AppSpacing.s12,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            // Thanh chọn & đảo chiều ngôn ngữ có hiệu ứng xoay mượt
            Container(
              padding: AppSpacing.symmetric(
                horizontal: AppSpacing.s10,
                vertical: AppSpacing.s7,
              ),
              decoration: BoxDecoration(
                color: AppColors.grey0,
                borderRadius: AppRadius.cardRadius,
                border: AppBorders.outline,
                boxShadow: AppShadows.level1,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: fastDur,
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: Text(
                        fromLabel,
                        key: ValueKey('from_$fromLabel'),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: designText(
                          AppTextSizes.mdSm,
                          weight: FontWeight.w700,
                          color: AppColors.petrolInk,
                        ),
                      ),
                    ),
                  ),
                  Material(
                    color: AppColors.petrolIconBg,
                    shape: const CircleBorder(),
                    child: InkWell(
                      key: const Key('dictSwapDirectionButton'),
                      customBorder: const CircleBorder(),
                      onTap: _swapDirection,
                      child: SizedBox(
                        width: 34,
                        height: 34,
                        child: AnimatedRotation(
                          turns: _swapTurns,
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 280),
                          curve: Curves.easeOutBack,
                          child: const Icon(
                            Icons.swap_horiz_rounded,
                            size: 19,
                            color: AppColors.petrolInk,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: fastDur,
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: Text(
                        toLabel,
                        key: ValueKey('to_$toLabel'),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: designText(
                          AppTextSizes.mdSm,
                          weight: FontWeight.w700,
                          color: AppColors.grey900,
                        ),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: fastDur,
                    curve: Curves.easeOutCubic,
                    child: _direction != DictionaryDirection.auto
                        ? Padding(
                            padding: AppSpacing.only(left: AppSpacing.xs),
                            child: Material(
                              color: AppColors.grey50,
                              shape: const StadiumBorder(
                                side: AppBorders.outlineSide,
                              ),
                              child: InkWell(
                                customBorder: const StadiumBorder(),
                                onTap: () {
                                  setState(
                                    () => _direction = DictionaryDirection.auto,
                                  );
                                  if (hasText) {
                                    unawaited(
                                      _translate(
                                        overrideDirection:
                                            DictionaryDirection.auto,
                                      ),
                                    );
                                  }
                                },
                                child: Padding(
                                  padding: AppSpacing.symmetric(
                                    horizontal: AppSpacing.s9,
                                    vertical: AppSpacing.s5,
                                  ),
                                  child: Text(
                                    context.tr('dictionary.direction.auto'),
                                    style: designText(
                                      AppTextSizes.xsLg,
                                      weight: FontWeight.w600,
                                      color: AppColors.grey700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),

            // Thông báo tải mô hình dịch câu ngoại tuyến (thu gọn mượt khi xong)
            AnimatedSize(
              duration: animDur,
              curve: Curves.easeOutCubic,
              child: !ctrl.sentenceModelReady
                  ? Padding(
                      padding: AppSpacing.top12,
                      child: _buildModelDownloadCard(ctrl),
                    )
                  : const SizedBox.shrink(),
            ),

            AppSpacing.gapH12,

            // Khung nhập câu sạch đẹp: vẽ viền bằng foregroundDecoration để không bị dải nền đáy che khuyết góc bo
            AnimatedContainer(
              duration: fastDur,
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                color: AppColors.grey0,
                borderRadius: AppRadius.lgRadius,
                boxShadow: _inputFocused
                    ? AppShadows.single(
                        color: AppColors.petrol.withValues(alpha: 0.12),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      )
                    : AppShadows.level1,
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: AppRadius.lgRadius,
                border: AppBorders.solid(
                  _inputFocused ? AppColors.petrol : AppColors.grey200,
                  width: _inputFocused ? 1.6 : 1.0,
                ),
              ),
              child: ClipRRect(
                borderRadius: AppRadius.lgRadius,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  // Dải tiêu đề nhỏ + nút xóa mượt ở góc phải
                  Padding(
                    padding: AppSpacing.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.s12,
                      AppSpacing.s10,
                      0,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: hasText
                                ? AppColors.petrol
                                : AppColors.grey300,
                            shape: BoxShape.circle,
                          ),
                        ),
                        AppSpacing.gapW7,
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: fastDur,
                            layoutBuilder: (current, previous) => Stack(
                              alignment: Alignment.centerLeft,
                              children: [...previous, ?current],
                            ),
                            child: Text(
                              hasText
                                  ? (activeDir == DictionaryDirection.viToEn
                                        ? context.tr(
                                            'dictionary.translate.sourceVi',
                                          )
                                        : context.tr(
                                            'dictionary.translate.sourceEn',
                                          ))
                                  : context.tr(
                                      'dictionary.translate.sourcePrompt',
                                    ),
                              key: ValueKey('lbl_${hasText}_$activeDir'),
                              style: designText(
                                AppTextSizes.sm,
                                weight: FontWeight.w600,
                                color: hasText
                                    ? AppColors.petrolInk
                                    : AppColors.grey500,
                              ),
                            ),
                          ),
                        ),
                        if (hasText) ...[
                          Text(
                            '${rawText.length}/600',
                            style: designText(
                              AppTextSizes.xsLg,
                              color: rawText.length > 540
                                  ? AppColors.warning300
                                  : AppColors.grey500,
                            ),
                          ),
                          AppSpacing.gapW6,
                        ],
                        AnimatedOpacity(
                          duration: fastDur,
                          opacity: hasText ? 1.0 : 0.0,
                          child: IgnorePointer(
                            ignoring: !hasText,
                            child: Material(
                              color: AppColors.grey50,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () {
                                  _inputController.clear();
                                  setState(() {
                                    _result = null;
                                    _lookupKeywords = const [];
                                    _error = null;
                                  });
                                },
                                child: const SizedBox(
                                  width: 26,
                                  height: 26,
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 15,
                                    color: AppColors.grey700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Ô nhập không viền lồng bên trong (override sạch toàn bộ InputDecorationTheme)
                  TextField(
                    key: const Key('offlineDictionarySentenceField'),
                    controller: _inputController,
                    focusNode: _inputFocus,
                    cursorColor: AppColors.petrol,
                    minLines: 3,
                    maxLines: 6,
                    maxLength: 600,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => unawaited(_translate()),
                    style: designText(
                      15.5,
                      color: AppColors.grey900,
                      height: 1.5,
                    ),
                    decoration: InputDecoration(
                      hintText: context.tr('dictionary.translate.inputHint'),
                      hintStyle: designText(
                        14.5,
                        color: AppColors.grey500,
                        height: 1.5,
                      ),
                      counterText: '',
                      filled: false,
                      isCollapsed: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      contentPadding: AppSpacing.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.s12,
                      ),
                    ),
                  ),

                  // Thanh công cụ đáy gọn gàng bên trong thẻ
                  Container(
                    padding: AppSpacing.fromLTRB(
                      AppSpacing.s12,
                      AppSpacing.s9,
                      AppSpacing.s12,
                      AppSpacing.s10,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.grey5,
                      border: Border(top: AppBorders.subtleSide),
                    ),
                    child: Row(
                      children: [
                        Material(
                          color: AppColors.grey50,
                          shape: const StadiumBorder(
                            side: AppBorders.outlineSide,
                          ),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: _pasteFromClipboard,
                            child: Padding(
                              padding: AppSpacing.symmetric(
                                horizontal: AppSpacing.s12,
                                vertical: AppSpacing.s7,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.content_paste_rounded,
                                    size: 15,
                                    color: AppColors.grey700,
                                  ),
                                  AppSpacing.gapW6,
                                  Text(
                                    context.tr('dictionary.translate.paste'),
                                    style: designText(
                                      AppTextSizes.smPlus,
                                      weight: FontWeight.w600,
                                      color: AppColors.grey800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        // Nút Dịch câu hiển thị rõ nét ở cả trạng thái bật & tắt
                        AnimatedScale(
                          scale: hasText && !_translating ? 1.0 : 0.97,
                          duration: fastDur,
                          curve: Curves.easeOutBack,
                          child: Material(
                            color: hasText
                                ? AppColors.petrol
                                : AppColors.grey100,
                            shape: const StadiumBorder(),
                            child: InkWell(
                              key: const Key('offlineDictionaryTranslateButton'),
                              customBorder: const StadiumBorder(),
                              onTap: _translating || !hasText
                                  ? null
                                  : () => unawaited(_translate()),
                              child: AnimatedContainer(
                                duration: fastDur,
                                curve: Curves.easeOutCubic,
                                padding: AppSpacing.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.s9,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_translating)
                                      const SizedBox.square(
                                        dimension: 15,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.grey0,
                                        ),
                                      )
                                    else
                                      Icon(
                                        Icons.translate_rounded,
                                        size: 16,
                                        color: hasText
                                            ? AppColors.grey0
                                            : AppColors.grey500,
                                      ),
                                    AppSpacing.gapW7,
                                    Text(
                                      _translating
                                          ? context.tr(
                                              'dictionary.translate.translating',
                                            )
                                          : context.tr(
                                              'dictionary.translate.translateButton',
                                            ),
                                      style: designText(
                                        AppTextSizes.mdSm,
                                        weight: FontWeight.w700,
                                        color: hasText
                                            ? AppColors.grey0
                                            : AppColors.grey500,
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
                  ),
                ],
              ),
              ),
            ),

            // Lỗi (hiện/ẩn mượt bằng AnimatedSize)
            AnimatedSize(
              duration: fastDur,
              curve: Curves.easeOutCubic,
              child: _error != null
                  ? Padding(
                      padding: AppSpacing.top12,
                      child: Container(
                        padding: AppSpacing.all12,
                        decoration: const BoxDecoration(
                          color: AppColors.error0,
                          borderRadius: AppRadius.mdRadius,
                          border: AppBorders.errorSoft,
                        ),
                        child: Text(
                          _error!,
                          style: designText(
                            AppTextSizes.mdSm,
                            color: AppColors.error200,
                            height: 1.4,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),

            // Kết quả bản dịch & chip từ vựng trượt mượt lên khi có kết quả
            AnimatedSize(
              duration: animDur,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: animDur,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.04),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: _result != null && _result!.translatedText.isNotEmpty
                    ? DictionaryTranslateResultSection(
                        key: ValueKey(
                          'result_${_result!.translatedText}_${_result!.resolvedDirection}',
                        ),
                        result: _result!,
                        lookupKeywords: _lookupKeywords,
                        speakingText: widget.speakingText,
                        copied: _copied,
                        onSpeak: widget.onSpeak,
                        onCopy: _copyTranslation,
                        onSwapDirection: _swapDirection,
                        onOpenWordDetail: widget.onOpenWordDetail,
                        onAskAiUpgrade: widget.onAskAiUpgrade == null
                            ? null
                            : () => widget.onAskAiUpgrade!(_result!),
                      )
                    : (!hasText
                          ? DictionaryTranslateSamplesSection(
                              key: const ValueKey('translateSamples'),
                              onSelectSample: (sampleText) {
                                _inputController.text = sampleText;
                                setState(() {});
                                unawaited(_translate());
                              },
                            )
                          : const SizedBox.shrink(
                              key: ValueKey('translateIdle'),
                            )),
              ),
            ),
          ],
        );
      },
    );
  }

}
