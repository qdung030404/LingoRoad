part of 'dictionary_translate_pane.dart';

extension _DictionaryTranslateActions on _DictionaryTranslatePaneState {
  Future<void> _translate({DictionaryDirection? overrideDirection}) async {
    final text = _inputController.text.trim();
    if (text.isEmpty) {
      _setState(() {
        _result = null;
        _lookupKeywords = const [];
        _error = null;
      });
      return;
    }

    _inputFocus.unfocus();
    final reqDir = overrideDirection ?? _direction;
    final reqId = ++_epoch;
    _setState(() {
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

      _setState(() {
        _result = res;
        _lookupKeywords = verified;
        _translating = false;
      });
    } catch (e) {
      if (!mounted || reqId != _epoch) return;
      _setState(() {
        _error = e is ApiFailure
            ? e.message
            : context.tr('dictionary.translate.errorGeneric');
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
    _setState(() {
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
      _setState(() {});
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
      _setState(() => _copied = true);
      _copyTimer = Timer(const Duration(milliseconds: 1800), () {
        if (mounted) _setState(() => _copied = false);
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


  Widget _buildModelDownloadCard(OfflineDictionaryController ctrl) {
    return Container(
      padding: AppSpacing.all14,
      decoration: BoxDecoration(
        color: AppColors.petrolBg,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.solid(AppColors.petrolBorder),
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
                decoration: const BoxDecoration(
                  color: AppColors.petrolIconBg,
                  borderRadius: AppRadius.smRadius,
                ),
                child: const Icon(
                  Icons.translate_rounded,
                  size: 19,
                  color: AppColors.petrolInk,
                ),
              ),
              AppSpacing.gapW10,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('dictionary.translate.modelTitle'),
                      style: designText(
                        AppTextSizes.md,
                        weight: FontWeight.w700,
                        color: AppColors.petrolDarkInk,
                      ),
                    ),
                    AppSpacing.gapH2,
                    Text(
                      context.tr('dictionary.translate.modelDescription'),
                      style: designText(
                        AppTextSizes.smPlus,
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
            AppSpacing.gapH8,
            Text(
              ctrl.sentenceModelError!,
              style: designText(AppTextSizes.sm, color: AppColors.error200),
            ),
          ],
          AppSpacing.gapH10,
          SizedBox(
            height: 42,
            child: ElevatedButton.icon(
              key: const Key('downloadSentenceModelButton'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.petrol,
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
                    ? context.tr('dictionary.translate.modelDownloading')
                    : context.tr('dictionary.translate.modelDownloadButton'),
                style: designText(
                  AppTextSizes.mdSm,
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
