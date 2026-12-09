import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../speaking/recording_waveform.dart';
import '../speaking/speaking_recorder.dart';
import '../vocabulary/vocabulary_tts_helper.dart';
import 'ai_tutor_controller.dart';
import 'ai_tutor_models.dart';

class AiTutorReadAloudPage extends StatefulWidget {
  const AiTutorReadAloudPage({
    super.key,
    required this.card,
    required this.controller,
    required this.accountId,
    this.recorder,
    this.ttsHelper,
    this.onSpeak,
    this.onStopSpeak,
  });

  final TutorPracticePromptCard card;
  final AiTutorController controller;
  final String accountId;
  final SpeakingRecorder? recorder;
  final VocabularyTtsHelper? ttsHelper;
  final Future<void> Function(String text)? onSpeak;
  final Future<void> Function()? onStopSpeak;

  @override
  State<AiTutorReadAloudPage> createState() => _AiTutorReadAloudPageState();
}

class _AiTutorReadAloudPageState extends State<AiTutorReadAloudPage>
    with SingleTickerProviderStateMixin {
  static const int _maxRecordingSeconds = 30;

  late final SpeakingRecorder _recorder =
      widget.recorder ?? DeviceSpeakingRecorder(widget.accountId);
  late final AnimationController _pulseController;
  VocabularyTtsHelper? _ownedTts;
  Timer? _elapsedTimer;
  int _elapsedSeconds = 0;
  bool _starting = false, _recording = false, _scoring = false, _speaking = false;
  String? _error;
  Json? _result;

  VocabularyTtsHelper get _effectiveTts =>
      widget.ttsHelper ?? (_ownedTts ??= VocabularyTtsHelper());

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _stopRecordingIndicators();
    if (widget.onStopSpeak != null) unawaited(widget.onStopSpeak!());
    if (widget.ttsHelper != null) unawaited(widget.ttsHelper!.stop());
    _ownedTts?.dispose();
    _pulseController.dispose();
    unawaited(_recorder.dispose());
    super.dispose();
  }

  Future<void> _playAudio(String rawText) async {
    final clean = rawText.trim();
    if (clean.isEmpty || _recording || _scoring || _speaking) return;
    setState(() => _speaking = true);
    try {
      if (widget.onSpeak != null) {
        await widget.onSpeak!(clean);
      } else if (!await _effectiveTts.speak(clean) && mounted) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(VocabularyTtsHelper.unavailableMessage)));
      }
    } finally {
      if (mounted) setState(() => _speaking = false);
    }
  }

  Future<void> _stopSpeakingAudio() async {
    if (_speaking && mounted) {
      setState(() => _speaking = false);
    } else {
      _speaking = false;
    }
    if (widget.onStopSpeak != null) await widget.onStopSpeak!();
    await (widget.ttsHelper ?? _ownedTts)?.stop();
  }

  void _startRecordingIndicators() {
    _elapsedTimer?.cancel();
    _elapsedSeconds = 0;
    if (!MediaQuery.disableAnimationsOf(context)) {
      _pulseController.repeat(reverse: true);
    }
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || !_recording) return timer.cancel();
      setState(() => _elapsedSeconds += 1);
      if (_elapsedSeconds >= _maxRecordingSeconds) unawaited(_toggleRecord());
    });
  }

  void _stopRecordingIndicators() {
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
    if (_pulseController.isAnimating) _pulseController.stop();
    _pulseController.value = 0;
  }

  String _formatElapsed(int s) =>
      '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  void _failScoring(String msg) {
    if (!mounted) return;
    setState(() {
      _scoring = false;
      _error = msg;
    });
  }

  Future<void> _toggleRecord() async {
    if (_scoring || _starting) return;
    if (!_recording) {
      await _stopSpeakingAudio();
      if (!mounted) return;
      setState(() {
        _starting = true;
        _error = null;
        _result = null;
      });
      try {
        if (!await _recorder.hasPermission()) {
          if (!mounted) return;
          _failScoring(context.tr('ai_tutor.readAloud.micPermissionRequired'));
          return;
        }
        await _recorder.start();
        if (!mounted) {
          unawaited(_recorder.stop());
          return;
        }
        setState(() => _recording = true);
        _startRecordingIndicators();
      } catch (e) {
        if (mounted) {
          _failScoring(context.tr('ai_tutor.readAloud.startRecordError', args: {'error': '$e'}));
        }
      } finally {
        _starting = false;
        if (mounted) setState(() {});
      }
      return;
    }

    _stopRecordingIndicators();
    setState(() {
      _recording = false;
      _scoring = true;
      _error = null;
    });
    try {
      final path = await _recorder.stop();
      if (path == null || path.isEmpty) {
        if (mounted) {
          _failScoring(context.tr('ai_tutor.readAloud.recordingNotFound'));
        }
        return;
      }
      final scored = await widget.controller.repository.scoreReadAloud(
        filePath: path,
        promptText: widget.card.promptEn,
      );
      if (!mounted) return;
      setState(() {
        _result = scored;
        _scoring = false;
      });
      _pushSummaryToChatbot(scored);
    } catch (e) {
      if (mounted) {
        _failScoring(
          e is ApiFailure
              ? e.message
              : context.tr('ai_tutor.readAloud.scoreFailed'),
        );
      }
    }
  }

  static int? _readOverall(Json? s) =>
      ((s?['overall'] ?? s?['pronunciation'] ?? s?['total']) as num?)?.round();

  static List<({String word, int score})> _extractScoredWords(Json? scored) {
    final raw = scored?['words'];
    if (raw is! List) return const [];
    return [
      for (final w in raw.whereType<Map>())
        if ((w['word'] ?? w['text'] ?? '').toString().trim()
            case final String t when t.isNotEmpty)
          if ((w['accuracyScore'] ?? w['accuracy_score'] ?? w['accuracy'] ?? w['score'])
              case final num s)
            (word: t, score: s.round()),
    ];
  }

  void _pushSummaryToChatbot(Json scored) {
    final overall = _readOverall(scored) ?? 0;
    final accuracy = (scored['accuracy'] as num?)?.round();
    final fluency = (scored['fluency'] as num?)?.round();
    final completeness = (scored['completeness'] as num?)?.round();
    final l10n = context.l10n;
    final highlights = <String>[
      if (accuracy != null) l10n.tr('ai_tutor.readAloud.highlightAccuracy', args: {'score': accuracy}),
      if (fluency != null) l10n.tr('ai_tutor.readAloud.highlightFluency', args: {'score': fluency}),
      if (completeness != null) l10n.tr('ai_tutor.readAloud.highlightCompleteness', args: {'score': completeness}),
    ];
    final weakWords = [
      for (final item in _extractScoredWords(scored))
        if (item.score < 70) item.word,
    ];
    if (weakWords.isNotEmpty) {
      highlights.add(l10n.tr('ai_tutor.readAloud.highlightWeakWords', args: {'words': weakWords.take(5).join(', ')}));
    }
    final summaryVi = (scored['feedback_vi'] ?? scored['feedbackVi'] ?? '').toString().trim();
    widget.controller.recordEvaluationSummary(
      TutorEvaluationSummaryCard(
        skill: 'SPEAKING_READ_ALOUD',
        title: widget.card.title,
        scoreLabel: '$overall/100',
        summaryVi: summaryVi.isNotEmpty
            ? summaryVi
            : l10n.tr('ai_tutor.readAloud.defaultSummary', args: {'score': overall}),
        highlights: highlights,
        followUpPrompt: weakWords.isNotEmpty
            ? 'Hướng dẫn mình cách phát âm chuẩn các từ: ${weakWords.take(5).join(', ')}.'
            : 'Cho mình mẹo cải thiện độ trôi chảy khi đọc đoạn văn "${widget.card.title}".',
      ),
    );
  }

  Widget _buildSampleButton(bool busy) {
    final iconColor = busy ? AppColors.grey400 : AppColors.primary700;
    final textColor = busy ? AppColors.grey500 : AppColors.grey900;
    return Material(
      color: _speaking ? AppColors.primary25 : AppColors.grey0,
      shape: const StadiumBorder(side: AppBorders.outlineSide),
      child: InkWell(
        key: const Key('readAloudListenSampleButton'),
        customBorder: const StadiumBorder(),
        onTap: busy ? null : () => _playAudio(widget.card.promptEn),
        child: Padding(
          padding: AppSpacing.symmetric(horizontal: AppSpacing.s11, vertical: AppSpacing.s7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.volume_up_rounded, size: 16, color: iconColor),
              AppSpacing.gapW5,
              Text(
                context.tr('ai_tutor.practice.listenSample'),
                style: designText(13, weight: FontWeight.w600, color: textColor),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPromptCard(bool busy) {
    final promptStyle = designText(16, weight: FontWeight.w500, color: AppColors.grey900, height: 1.6);
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.card.title,
                  style: designHeading(17, color: AppColors.grey900),
                ),
              ),
              AppSpacing.gapSm,
              _buildSampleButton(busy),
            ],
          ),
          AppSpacing.gapH12,
          Container(
            width: double.infinity,
            padding: AppSpacing.all14,
            decoration: const BoxDecoration(
              color: AppColors.grey25,
              borderRadius: AppRadius.cardSm,
              border: AppBorders.subtle,
            ),
            child: ContextualLookupText.plain(
              widget.card.promptEn,
              style: promptStyle,
            ),
          ),
          if (widget.card.hintsVi.isNotEmpty) ...[
            AppSpacing.gapMd,
            for (final hint in widget.card.hintsVi)
              Padding(
                padding: AppSpacing.bottom4,
                child: Text(
                  '• $hint',
                  style: designText(13, color: AppColors.grey700, height: 1.4),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultCard(int overall) {
    final acc = (_result?['accuracy'] as num?)?.round();
    final flu = (_result?['fluency'] as num?)?.round();
    final comp = (_result?['completeness'] as num?)?.round();
    final words = _extractScoredWords(_result);

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(
              'ai_tutor.readAloud.resultTitle',
              args: {'score': overall},
            ),
            style: designHeading(17, color: AppColors.grey900),
          ),
          if (acc != null || flu != null || comp != null) ...[
            AppSpacing.gapH12,
            _metricsRow(context, acc, flu, comp),
          ],
          if (words.isNotEmpty) ...[
            AppSpacing.gapMd,
            Text(
              context.tr('ai_tutor.readAloud.wordDetailsHint'),
              style: designText(12.5, weight: FontWeight.w600, color: AppColors.grey700),
            ),
            AppSpacing.gapSm,
            Wrap(
              key: const Key('readAloudWordsMap'),
              spacing: 6,
              runSpacing: 6,
              children: [
                for (int i = 0; i < words.length; i++)
                  _wordChip(
                    Key('readAloudWordChip_$i'),
                    words[i].word,
                    words[i].score,
                    () => _playAudio(words[i].word),
                  ),
              ],
            ),
          ],
          AppSpacing.gapH12,
          Text(
            context.tr('ai_tutor.readAloud.sentToChatHint'),
            style: designText(13, color: AppColors.grey700, height: 1.45),
          ),
          AppSpacing.gapMd,
          CustomAppButton(
            text: context.tr('ai_tutor.readAloud.backToTutor'),
            borderRadius: AppRadius.pill,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final overall = _readOverall(_result) ?? 0;
    final busy = _recording || _scoring;
    final elapsedLabel =
        '${_formatElapsed(_elapsedSeconds)} / ${_formatElapsed(_maxRecordingSeconds)}';

    return LookupScope(
      enabled: !busy,
      defaultSource: 'speaking',
      cefr: widget.card.cefr,
      tutor: widget.controller,
      child: FigmaPage(
        title: context.tr(
          'ai_tutor.readAloud.pageTitle',
          args: {'cefr': widget.card.cefr},
        ),
        color: AppColors.grey25,
        minimumTopInset: 20,
        child: SingleChildScrollView(
          padding: AppSpacing.allMd,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildPromptCard(busy),
              AppSpacing.gapLg,
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: _recording
                    ? _liveRecordingBanner(context, _pulseController, elapsedLabel, _recorder.amplitudes)
                    : (_scoring ? _scoringBanner(context) : const SizedBox.shrink()),
              ),
              CustomAppButton(
                text: _scoring
                    ? context.tr('ai_tutor.readAloud.scoringButton')
                    : (_recording
                          ? context.tr('ai_tutor.readAloud.stopAndScore')
                          : context.tr('ai_tutor.readAloud.startRecording')),
                borderRadius: AppRadius.pill,
                onPressed: (_scoring || _starting) ? null : _toggleRecord,
              ),
              if (_error != null) ...[
                AppSpacing.gapMd,
                Text(
                  _error!,
                  style: designText(14, color: AppColors.error100),
                ),
              ],
              if (_result != null) ...[
                AppSpacing.gapLg,
                _buildResultCard(overall),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Widget _metricsRow(BuildContext context, int? acc, int? flu, int? comp) => Row(
  children: [
    Expanded(child: _metricTile(const Key('readAloudMetricAccuracy'), context.tr('ai_tutor.readAloud.metricAccuracy'), acc)),
    AppSpacing.gapSm,
    Expanded(child: _metricTile(const Key('readAloudMetricFluency'), context.tr('ai_tutor.readAloud.metricFluency'), flu)),
    AppSpacing.gapSm,
    Expanded(child: _metricTile(const Key('readAloudMetricCompleteness'), context.tr('ai_tutor.readAloud.metricCompleteness'), comp)),
  ],
);

Widget _scoringBanner(BuildContext context) => Container(
  key: const ValueKey('ai-tutor-scoring'),
  margin: AppSpacing.bottom16,
  padding: AppSpacing.cardPadding,
  decoration: BoxDecoration(
    color: AppColors.grey0,
    borderRadius: AppRadius.cardRadius,
    border: AppBorders.subtle,
    boxShadow: AppShadows.level1,
  ),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      SizedBox(
        width: AppSpacing.s20,
        height: AppSpacing.s20,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: AppColors.primary600,
        ),
      ),
      AppSpacing.gapSm,
      Flexible(
        child: Text(
          context.tr('ai_tutor.readAloud.scoringBanner'),
          style: designText(14, weight: FontWeight.w600, color: AppColors.grey800),
        ),
      ),
    ],
  ),
);

Widget _metricTile(Key tileKey, String label, int? score) {
  final scoreColor = switch (score) {
    null => AppColors.grey500,
    < 70 => AppColors.error200,
    < 85 => AppColors.warning300,
    _ => AppColors.success200,
  };
  return Container(
    key: tileKey,
    padding: AppSpacing.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.s10),
    decoration: const BoxDecoration(
      color: AppColors.grey25,
      borderRadius: AppRadius.cardSm,
      border: AppBorders.subtle,
    ),
    child: Column(
      children: [
        Text(
          score != null ? '$score' : '--',
          style: designHeading(18, color: scoreColor),
        ),
        AppSpacing.gapH3,
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: designText(12, weight: FontWeight.w600, color: AppColors.grey700),
        ),
      ],
    ),
  );
}

Widget _wordChip(Key chipKey, String word, int score, VoidCallback onTap) {
  final isWeak = score < 70;
  final isMedium = score >= 70 && score <= 84;
  final bg = isWeak
      ? AppColors.error0
      : (isMedium ? AppColors.warning0 : AppColors.success0);
  final border = isWeak
      ? AppColors.error25
      : (isMedium ? AppColors.warning25 : AppColors.success25);
  final fg = isWeak
      ? AppColors.error200
      : (isMedium ? AppColors.warning300 : AppColors.success200);

  return Material(
    color: bg,
    borderRadius: AppRadius.tagRadius,
    child: InkWell(
      key: chipKey,
      borderRadius: AppRadius.tagRadius,
      onTap: onTap,
      child: Container(
        padding: AppSpacing.chipMdPadding,
        decoration: BoxDecoration(
          borderRadius: AppRadius.tagRadius,
          border: AppBorders.solid(border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              word,
              style: designText(13.5, weight: isWeak ? FontWeight.w700 : FontWeight.w600, color: fg),
            ),
            if (isWeak) ...[
              AppSpacing.gapW4,
              Icon(Icons.volume_up_rounded, size: 13, color: fg),
            ],
          ],
        ),
      ),
    ),
  );
}

Widget _pulseMicIcon(Animation<double> pulse) => AnimatedBuilder(
  animation: pulse,
  builder: (context, _) {
    final scale = 1.0 + pulse.value * 0.28;
    final alpha = 0.28 * (1.0 - pulse.value * 0.55);
    return SizedBox(
      width: AppSpacing.lg + AppSpacing.md,
      height: AppSpacing.lg + AppSpacing.md,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.scale(
            scale: scale,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.error100.withValues(alpha: alpha),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
              color: AppColors.error100,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.mic_rounded, size: 18, color: AppColors.grey0),
          ),
        ],
      ),
    );
  },
);

Widget _liveRecordingBanner(
  BuildContext context,
  Animation<double> pulse,
  String elapsedLabel,
  Stream<double> amplitudes,
) => Container(
  key: const ValueKey('ai-tutor-live-recording'),
  margin: AppSpacing.bottom16,
  padding: AppSpacing.cardPadding,
  decoration: BoxDecoration(
    color: AppColors.grey0,
    borderRadius: AppRadius.cardRadius,
    border: AppBorders.solid(AppColors.error100),
    boxShadow: AppShadows.level1,
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          _pulseMicIcon(pulse),
          AppSpacing.gapSm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('ai_tutor.readAloud.recordingTitle'),
                  style: designText(14, weight: FontWeight.w700, color: AppColors.error200),
                ),
                Text(
                  context.tr('ai_tutor.readAloud.recordingSubtitle'),
                  style: designText(12, color: AppColors.grey600),
                ),
              ],
            ),
          ),
          AppSpacing.gapSm,
          Container(
            padding: AppSpacing.chipSmPadding,
            decoration: const BoxDecoration(
              color: AppColors.error0,
              borderRadius: AppRadius.tagRadius,
            ),
            child: Text(
              elapsedLabel,
              style: designText(12, weight: FontWeight.w700, color: AppColors.error200),
            ),
          ),
        ],
      ),
      AppSpacing.gapSm,
      RecordingWaveform(amplitudes: amplitudes),
    ],
  ),
);
