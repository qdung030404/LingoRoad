import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shadows.dart';
import '../../shared/figma_widgets.dart';
import 'dictionary_theme.dart';
import 'dictionary_translate_widgets.dart';
import 'offline_dictionary_controller.dart';
import 'offline_dictionary_models.dart';
import 'offline_sentence_translator.dart';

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

  Future<void> _translate({DictionaryDirection? overrideDirection}) async {
    final text = _inputController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _result = null;
        _lookupKeywords = const [];
        _error = null;
      });
      return;
    }

    _inputFocus.unfocus();
    final reqDir = overrideDirection ?? _direction;
    final reqId = ++_epoch;
    setState(() {
      _translating = true;
      _error = null;
      _copied = false;
    });

    try {
      final res = await widget.controller.translateSentence(
        text,
        direction: reqDir,
      );
      if (!mounted || reqId != _epoch) return;

      final candidates = extractEnglishKeywordsFromSentence(res.englishSegment);
      final verified = <String>[];
      for (final word in candidates) {
        final detail = await widget.controller.lookupWord(
          word,
          recordHistory: false,
        );
        if (!mounted || reqId != _epoch) return;
        if (detail != null) {
          verified.add(detail.word);
        }
      }

      setState(() {
        _result = res;
        _lookupKeywords = verified;
        _translating = false;
      });
    } catch (e) {
      if (!mounted || reqId != _epoch) return;
      setState(() {
        _error = e is ApiFailure
            ? e.message
            : 'Không thể dịch câu lúc này. Kiểm tra gói dịch câu và thử lại.';
        _translating = false;
      });
    }
  }

  void _swapDirection() {
    final current = _result?.resolvedDirection ??
        (_direction == DictionaryDirection.viToEn
            ? DictionaryDirection.viToEn
            : DictionaryDirection.enToVi);
    final next = current == DictionaryDirection.enToVi
        ? DictionaryDirection.viToEn
        : DictionaryDirection.enToVi;
    setState(() {
      _direction = next;
      _swapTurns += 0.5;
    });
    if (_inputController.text.trim().isNotEmpty) {
      unawaited(_translate(overrideDirection: next));
    }
  }

  Future<void> _pasteFromClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final pasted = data?.text?.trim() ?? '';
      if (!mounted || pasted.isEmpty) return;
      _inputController.text = pasted;
      _inputController.selection = TextSelection.collapsed(
        offset: pasted.length,
      );
      setState(() {});
      if (widget.controller.sentenceModelReady) {
        unawaited(_translate());
      }
    } catch (_) {}
  }

  Future<void> _copyTranslation(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      _copyTimer?.cancel();
      setState(() => _copied = true);
      _copyTimer = Timer(const Duration(milliseconds: 1800), () {
        if (mounted) setState(() => _copied = false);
      });
    } catch (_) {}
  }

  Future<void> _downloadModelAndTranslate() async {
    final ok = await widget.controller.ensureSentenceModelReady();
    if (!mounted) return;
    if (ok && _inputController.text.trim().isNotEmpty) {
      unawaited(_translate());
    }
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
              ? 'Tự động · Việt'
              : 'Tự động · Anh')
        : (activeDir == DictionaryDirection.viToEn
              ? 'Tiếng Việt'
              : 'Tiếng Anh');
    final toLabel = activeDir == DictionaryDirection.viToEn
        ? 'Tiếng Anh'
        : 'Tiếng Việt';

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            // Thanh chọn & đảo chiều ngôn ngữ có hiệu ứng xoay mượt
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.grey0,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.grey200),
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
                          13,
                          weight: FontWeight.w700,
                          color: DictionaryPalette.petrolInk,
                        ),
                      ),
                    ),
                  ),
                  Material(
                    color: DictionaryPalette.petrolIconBg,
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
                            color: DictionaryPalette.petrolInk,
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
                          13,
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
                            padding: const EdgeInsets.only(left: 4),
                            child: Material(
                              color: AppColors.grey50,
                              shape: const StadiumBorder(
                                side: BorderSide(color: AppColors.grey200),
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  child: Text(
                                    'Tự động',
                                    style: designText(
                                      11.5,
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
                      padding: const EdgeInsets.only(top: 12),
                      child: _buildModelDownloadCard(ctrl),
                    )
                  : const SizedBox.shrink(),
            ),

            const SizedBox(height: 12),

            // Khung nhập câu sạch đẹp: vẽ viền bằng foregroundDecoration để không bị dải nền đáy che khuyết góc bo
            AnimatedContainer(
              duration: fastDur,
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                color: AppColors.grey0,
                borderRadius: BorderRadius.circular(20),
                boxShadow: _inputFocused
                    ? [
                        BoxShadow(
                          color: DictionaryPalette.petrol.withValues(
                            alpha: 0.12,
                          ),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : AppShadows.level1,
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _inputFocused
                      ? DictionaryPalette.petrol
                      : AppColors.grey200,
                  width: _inputFocused ? 1.6 : 1.0,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  // Dải tiêu đề nhỏ + nút xóa mượt ở góc phải
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 10, 0),
                    child: Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: hasText
                                ? DictionaryPalette.petrol
                                : AppColors.grey300,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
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
                                        ? 'Văn bản tiếng Việt'
                                        : 'Văn bản tiếng Anh')
                                  : 'Văn bản cần dịch',
                              key: ValueKey('lbl_${hasText}_$activeDir'),
                              style: designText(
                                12,
                                weight: FontWeight.w600,
                                color: hasText
                                    ? DictionaryPalette.petrolInk
                                    : AppColors.grey500,
                              ),
                            ),
                          ),
                        ),
                        if (hasText) ...[
                          Text(
                            '${rawText.length}/600',
                            style: designText(
                              11.5,
                              color: rawText.length > 540
                                  ? AppColors.warning300
                                  : AppColors.grey500,
                            ),
                          ),
                          const SizedBox(width: 6),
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
                    cursorColor: DictionaryPalette.petrol,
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
                      hintText:
                          'Nhập hoặc dán câu tiếng Anh hoặc tiếng Việt…',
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
                      contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    ),
                  ),

                  // Thanh công cụ đáy gọn gàng bên trong thẻ
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
                    decoration: const BoxDecoration(
                      color: AppColors.grey5,
                      border: Border(top: BorderSide(color: AppColors.grey100)),
                    ),
                    child: Row(
                      children: [
                        Material(
                          color: AppColors.grey50,
                          shape: const StadiumBorder(
                            side: BorderSide(color: AppColors.grey200),
                          ),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: _pasteFromClipboard,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.content_paste_rounded,
                                    size: 15,
                                    color: AppColors.grey700,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Dán',
                                    style: designText(
                                      12.5,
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
                                ? DictionaryPalette.petrol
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
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 9,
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
                                    const SizedBox(width: 7),
                                    Text(
                                      _translating ? 'Đang dịch…' : 'Dịch câu',
                                      style: designText(
                                        13,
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
                      padding: const EdgeInsets.only(top: 12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error0,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.error25),
                        ),
                        child: Text(
                          _error!,
                          style: designText(
                            13,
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

  Widget _buildModelDownloadCard(OfflineDictionaryController ctrl) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DictionaryPalette.petrolBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DictionaryPalette.petrolBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: DictionaryPalette.petrolIconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.translate_rounded,
                  size: 19,
                  color: DictionaryPalette.petrolInk,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tải gói dịch câu ngoại tuyến (~30 MB)',
                      style: designText(
                        13.5,
                        weight: FontWeight.w700,
                        color: DictionaryPalette.petrolDarkInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tải một lần về máy để dịch cả câu Anh ↔ Việt tức thì, không cần AI hay Internet.',
                      style: designText(
                        12.5,
                        color: AppColors.grey700,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (ctrl.sentenceModelError != null) ...[
            const SizedBox(height: 8),
            Text(
              ctrl.sentenceModelError!,
              style: designText(12, color: AppColors.error200),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            height: 42,
            child: ElevatedButton.icon(
              key: const Key('downloadSentenceModelButton'),
              style: ElevatedButton.styleFrom(
                backgroundColor: DictionaryPalette.petrol,
                foregroundColor: AppColors.grey0,
                elevation: 0,
                minimumSize: const Size.fromHeight(42),
                shape: const StadiumBorder(),
              ),
              onPressed: ctrl.sentenceModelDownloading
                  ? null
                  : () => unawaited(_downloadModelAndTranslate()),
              icon: ctrl.sentenceModelDownloading
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.grey0,
                      ),
                    )
                  : const Icon(Icons.download_rounded, size: 18),
              label: Text(
                ctrl.sentenceModelDownloading
                    ? 'Đang tải mô hình dịch câu…'
                    : 'Tải mô hình dịch câu ngay',
                style: designText(
                  13,
                  weight: FontWeight.w600,
                  color: AppColors.grey0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
