import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../speaking/recording_waveform.dart';
import '../speaking/speaking_recorder.dart';
import 'ai_tutor_controller.dart';
import 'ai_tutor_models.dart';

class AiTutorReadAloudPage extends StatefulWidget {
  const AiTutorReadAloudPage({
    super.key,
    required this.card,
    required this.controller,
    required this.accountId,
    this.recorder,
  });

  final TutorPracticePromptCard card;
  final AiTutorController controller;
  final String accountId;
  final SpeakingRecorder? recorder;

  @override
  State<AiTutorReadAloudPage> createState() => _AiTutorReadAloudPageState();
}

class _AiTutorReadAloudPageState extends State<AiTutorReadAloudPage>
    with SingleTickerProviderStateMixin {
  static const int _maxRecordingSeconds = 30;

  late final SpeakingRecorder _recorder =
      widget.recorder ?? DeviceSpeakingRecorder(widget.accountId);
  late final AnimationController _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  Timer? _elapsedTimer;
  int _elapsedSeconds = 0;
  bool _starting = false;
  bool _recording = false;
  bool _scoring = false;
  String? _error;
  Json? _result;

  @override
  void dispose() {
    _stopRecordingIndicators();
    _pulseController.dispose();
    unawaited(_recorder.dispose());
    super.dispose();
  }

  void _startRecordingIndicators() {
    _elapsedTimer?.cancel();
    _elapsedSeconds = 0;
    if (!MediaQuery.disableAnimationsOf(context)) {
      _pulseController.repeat(reverse: true);
    }
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || !_recording) {
        timer.cancel();
        return;
      }
      setState(() => _elapsedSeconds += 1);
      if (_elapsedSeconds >= _maxRecordingSeconds) {
        unawaited(_toggleRecord());
      }
    });
  }

  void _stopRecordingIndicators() {
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
    if (_pulseController.isAnimating) {
      _pulseController.stop();
    }
    _pulseController.value = 0;
  }

  String _formatElapsed(int seconds) {
    final mins = seconds ~/ 60;
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _toggleRecord() async {
    if (_scoring || _starting) return;
    if (!_recording) {
      setState(() {
        _starting = true;
        _error = null;
        _result = null;
      });
      try {
        final granted = await _recorder.hasPermission();
        if (!granted) {
          if (mounted) {
            setState(
              () => _error = 'Vui lòng cấp quyền micro để ghi âm luyện nói.',
            );
          }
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
          setState(() => _error = 'Không thể bắt đầu ghi âm: $e');
        }
      } finally {
        if (mounted) {
          setState(() => _starting = false);
        } else {
          _starting = false;
        }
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
          setState(() {
            _scoring = false;
            _error = 'Không tìm thấy bản ghi âm. Hãy thử lại nhé.';
          });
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
        setState(() {
          _scoring = false;
          _error = e is ApiFailure
              ? e.message
              : 'Chưa chấm được phát âm. Vui lòng thử lại.';
        });
      }
    }
  }

  void _pushSummaryToChatbot(Json scored) {
    final overall =
        ((scored['overall'] ?? scored['pronunciation'] ?? scored['total'])
                as num?)
            ?.round() ??
        0;
    final accuracy = (scored['accuracy'] as num?)?.round();
    final fluency = (scored['fluency'] as num?)?.round();
    final completeness = (scored['completeness'] as num?)?.round();

    final highlights = <String>[
      if (accuracy != null) 'Độ chính xác phát âm: $accuracy/100',
      if (fluency != null) 'Độ trôi chảy: $fluency/100',
      if (completeness != null) 'Độ đầy đủ: $completeness/100',
    ];

    final weakWords = <String>[];
    final words = scored['words'];
    if (words is List) {
      for (final w in words.whereType<Map>()) {
        final score = (w['accuracy'] ?? w['score']) as num?;
        final text = (w['word'] ?? w['text'] ?? '').toString().trim();
        if (text.isNotEmpty && score != null && score < 70) {
          weakWords.add(text);
        }
      }
    }
    if (weakWords.isNotEmpty) {
      highlights.add('Từ cần luyện thêm: ${weakWords.take(5).join(', ')}');
    }

    final summaryVi =
        (scored['feedback_vi'] ?? scored['feedbackVi'] ?? '').toString().trim();
    widget.controller.recordEvaluationSummary(
      TutorEvaluationSummaryCard(
        skill: 'SPEAKING_READ_ALOUD',
        title: widget.card.title,
        scoreLabel: '$overall/100',
        summaryVi: summaryVi.isNotEmpty
            ? summaryVi
            : 'Điểm phát âm tổng thể của bạn đạt $overall/100.',
        highlights: highlights,
        followUpPrompt: weakWords.isNotEmpty
            ? 'Hướng dẫn mình cách phát âm chuẩn các từ: ${weakWords.take(5).join(', ')}.'
            : 'Cho mình mẹo cải thiện độ trôi chảy khi đọc đoạn văn "${widget.card.title}".',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final overall =
        ((_result?['overall'] ?? _result?['pronunciation'] ?? _result?['total'])
                as num?)
            ?.round();
    return LookupScope(
      enabled: !(_recording || _scoring),
      defaultSource: 'speaking',
      cefr: widget.card.cefr,
      tutor: widget.controller,
      child: Scaffold(
      backgroundColor: AppColors.grey25,
      appBar: AppBar(
        title: Text(
          'Luyện nói · ${widget.card.cefr}',
          style: designHeading(18, color: AppColors.grey900),
        ),
        backgroundColor: AppColors.grey0,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: AppColors.grey0,
                  borderRadius: AppRadius.cardRadius,
                  border: Border.all(color: AppColors.primary200),
                  boxShadow: AppShadows.level1,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.card.title,
                      style: designHeading(17, color: AppColors.grey900),
                    ),
                    AppSpacing.gapSm,
                    ContextualLookupText.plain(
                      widget.card.promptEn,
                      style: designText(
                        16,
                        weight: FontWeight.w500,
                        color: AppColors.grey900,
                        height: 1.6,
                      ),
                    ),
                    if (widget.card.hintsVi.isNotEmpty) ...[
                      AppSpacing.gapMd,
                      for (final hint in widget.card.hintsVi)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Text(
                            '• $hint',
                            style: designText(
                              13,
                              color: AppColors.grey700,
                              height: 1.4,
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              AppSpacing.gapLg,
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: _recording
                    ? _LiveRecordingBanner(
                        key: const ValueKey('ai-tutor-live-recording'),
                        pulse: _pulseController,
                        elapsedLabel:
                            '${_formatElapsed(_elapsedSeconds)} / ${_formatElapsed(_maxRecordingSeconds)}',
                        amplitudes: _recorder.amplitudes,
                      )
                    : _scoring
                    ? Container(
                        key: const ValueKey('ai-tutor-scoring'),
                        margin: const EdgeInsets.only(bottom: AppSpacing.md),
                        padding: AppSpacing.cardPadding,
                        decoration: BoxDecoration(
                          color: AppColors.grey0,
                          borderRadius: AppRadius.cardRadius,
                          border: Border.all(color: AppColors.primary200),
                          boxShadow: AppShadows.level1,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.primary600,
                              ),
                            ),
                            AppSpacing.gapSm,
                            Flexible(
                              child: Text(
                                'Đang phân tích và chấm phát âm…',
                                style: designText(
                                  14,
                                  weight: FontWeight.w600,
                                  color: AppColors.grey800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              CustomAppButton(
                text: _scoring
                    ? 'Đang chấm phát âm...'
                    : _recording
                    ? 'Dừng & Chấm điểm'
                    : 'Bắt đầu ghi âm',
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
                Container(
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: AppColors.success0,
                    borderRadius: AppRadius.cardRadius,
                    border: Border.all(color: AppColors.success100),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kết quả phát âm: ${overall ?? 0}/100',
                        style: designHeading(17, color: AppColors.success300),
                      ),
                      AppSpacing.gapSm,
                      Text(
                        'Kết quả tóm tắt đã được gửi về khung chat Trợ lý AI để bạn hỏi thêm cách sửa phát âm.',
                        style: designText(
                          13,
                          color: AppColors.grey800,
                          height: 1.45,
                        ),
                      ),
                      AppSpacing.gapMd,
                      CustomAppButton(
                        text: 'Quay lại Trợ lý AI',
                        isSecondary: true,
                        onPressed: () => Navigator.of(context).pop(true),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _LiveRecordingBanner extends StatelessWidget {
  const _LiveRecordingBanner({
    super.key,
    required this.pulse,
    required this.elapsedLabel,
    required this.amplitudes,
  });

  final Animation<double> pulse;
  final String elapsedLabel;
  final Stream<double> amplitudes;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.error100),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AnimatedBuilder(
                animation: pulse,
                builder: (context, _) {
                  final scale = 1.0 + pulse.value * 0.28;
                  final ringAlpha = 0.28 * (1.0 - pulse.value * 0.55);
                  return SizedBox(
                    width: 40,
                    height: 40,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Transform.scale(
                          scale: scale,
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppColors.error100.withValues(
                                alpha: ringAlpha,
                              ),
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
                          child: const Icon(
                            Icons.mic_rounded,
                            size: 18,
                            color: AppColors.grey0,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              AppSpacing.gapSm,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AnimatedBuilder(
                          animation: pulse,
                          builder: (context, _) => Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: AppColors.error100.withValues(
                                alpha: 0.4 + 0.6 * (1.0 - pulse.value),
                              ),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        AppSpacing.gapXs,
                        Flexible(
                          child: Text(
                            'Đang ghi âm...',
                            style: designText(
                              14,
                              weight: FontWeight.w700,
                              color: AppColors.error200,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Hãy đọc to và rõ đoạn văn phía trên',
                      style: designText(12, color: AppColors.grey600),
                    ),
                  ],
                ),
              ),
              AppSpacing.gapSm,
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.error0,
                  borderRadius: AppRadius.tagRadius,
                ),
                child: Text(
                  elapsedLabel,
                  style: designText(
                    12,
                    weight: FontWeight.w700,
                    color: AppColors.error200,
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.gapSm,
          RecordingWaveform(amplitudes: amplitudes),
        ],
      ),
    );
  }
}
