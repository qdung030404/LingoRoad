import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_feedback.dart';
import '../../shared/assessment_ui.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart' show designHeading, designText;
import '../ai_tutor/ai_tutor_overlay_host.dart';
import '../speaking/recording_waveform.dart';
import '../speaking/speaking_recorder.dart';
import '../speaking/speaking_repository.dart';
import 'level_up_controller.dart';
import 'level_up_models.dart';
import '../learning/learning_home_navigation.dart';

String _generateUuidV4() {
  final rng = Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int b) => b.toRadixString(16).padLeft(2, '0');
  final h = bytes.map(hex).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20, 32)}';
}

class LevelUpSpeakingStagePage extends StatefulWidget {
  const LevelUpSpeakingStagePage({
    super.key,
    required this.controller,
    required this.sessionId,
    required this.speakingRepository,
    this.recorder,
    this.accountId = 'learner',
  });

  final LevelUpController controller;
  final String sessionId;
  final SpeakingRepository speakingRepository;
  final SpeakingRecorder? recorder;
  final String accountId;

  @override
  State<LevelUpSpeakingStagePage> createState() =>
      _LevelUpSpeakingStagePageState();
}

class _LevelUpSpeakingStagePageState extends State<LevelUpSpeakingStagePage> {
  late final SpeakingRecorder _recorder =
      widget.recorder ?? DeviceSpeakingRecorder(widget.accountId);
  late final bool _ownsRecorder = widget.recorder == null;

  static const int _maxSyncAttempts = 40;

  bool _recording = false;
  bool _stopping = false;
  bool _uploading = false;
  bool _polling = false;
  bool _syncInFlight = false;
  int _syncAttempts = 0;
  int _seconds = 0;
  String? _audioPath;
  String? _errorMessage;
  Timer? _clock;
  Timer? _syncTimer;

  LevelUpStage? get _stage => widget.controller.session?.stageFor('SPEAKING');

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    if (_stage?.speakingProcessing == true) {
      _startSyncPolling();
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _syncTimer?.cancel();
    widget.controller.removeListener(_onChanged);
    if (_ownsRecorder) {
      unawaited(_recorder.dispose());
    }
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    if (_stage?.speakingProcessing == true &&
        _syncTimer == null &&
        _errorMessage == null) {
      _startSyncPolling();
    } else if (_stage?.speakingProcessing != true) {
      _syncTimer?.cancel();
      _syncTimer = null;
      _polling = false;
    }
    setState(() {});
  }

  void _startSyncPolling() {
    _polling = true;
    _syncAttempts = 0;
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (_syncInFlight) return;
      _syncAttempts += 1;
      if (_syncAttempts > _maxSyncAttempts) {
        _syncTimer?.cancel();
        _syncTimer = null;
        if (!mounted) return;
        const msg =
            'Hệ thống AI chấm nói phản hồi chậm. Vui lòng thử kiểm tra lại sau.';
        setState(() {
          _polling = false;
          _errorMessage = msg;
        });
        showAppFeedback(context, msg);
        return;
      }
      _syncInFlight = true;
      try {
        final res = await widget.controller.syncSpeaking(widget.sessionId);
        if (!mounted) return;
        if (res == null) {
          _syncTimer?.cancel();
          _syncTimer = null;
          final msg =
              widget.controller.error ??
              'Hệ thống AI chấm nói đang bận. Lượt thi của bạn vẫn được giữ nguyên, hãy thử ghi âm lại.';
          setState(() {
            _polling = false;
            _errorMessage = msg;
          });
          showAppFeedback(context, msg);
          unawaited(widget.controller.refreshSession(widget.sessionId));
          return;
        }
        if (!res.processing) {
          _syncTimer?.cancel();
          _syncTimer = null;
          setState(() => _polling = false);
        }
      } finally {
        _syncInFlight = false;
      }
    });
  }

  String _formatSeconds(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _toggleRecord(int maxSeconds) async {
    if (_uploading || _polling) return;
    if (_recording) {
      await _stopRecording();
      return;
    }

    setState(() => _errorMessage = null);
    try {
      final granted = await _recorder.hasPermission();
      if (!mounted) return;
      if (!granted) {
        setState(() {
          _errorMessage =
              'Chưa có quyền micro. Vui lòng cấp quyền micro trong cài đặt rồi thử lại.';
        });
        return;
      }
      if (_recorder is DeviceSpeakingRecorder) {
        (_recorder).maxSeconds = maxSeconds;
      }
      await _recorder.start();
      if (!mounted) return;
      setState(() {
        _recording = true;
        _audioPath = null;
        _seconds = 0;
      });
      _clock?.cancel();
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || !_recording) return;
        setState(() => _seconds += 1);
        if (_seconds >= maxSeconds) {
          unawaited(_stopRecording());
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'Không khởi động được bộ thu âm.');
      }
    }
  }

  Future<void> _stopRecording() async {
    if (_stopping) return;
    _stopping = true;
    _clock?.cancel();
    try {
      final path = await _recorder.stop();
      if (!mounted) return;
      setState(() {
        _recording = false;
        _audioPath = path;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _recording = false;
        _errorMessage = 'Không thể lưu bản ghi âm. Vui lòng thử ghi âm lại.';
      });
    } finally {
      _stopping = false;
    }
  }

  Future<void> _submitAudio(LevelUpPublicSpeakingPrompt prompt) async {
    final path = _audioPath;
    if (path == null || _uploading || _recording) return;
    setState(() {
      _uploading = true;
      _errorMessage = null;
    });
    try {
      final reqId = _generateUuidV4();
      final created = await widget.speakingRepository.create(
        prompt.promptId,
        reqId,
      );
      final submissionId = (created['id'] ?? '').toString();
      if (submissionId.isEmpty) {
        throw const ApiFailure('Không tạo được lượt nộp Speaking.');
      }
      await widget.speakingRepository.upload(submissionId, path);
      final res = await widget.controller.submitSpeaking(
        widget.sessionId,
        submissionId: submissionId,
      );
      if (!mounted) return;
      if (res == null) {
        setState(() {
          _errorMessage =
              widget.controller.error ??
              'Dịch vụ AI tạm thời quá tải. Lượt thi của bạn vẫn được giữ nguyên.';
        });
        return;
      }
      if (res.processing) {
        _startSyncPolling();
      }
    } catch (e) {
      if (!mounted) return;
      final message = e is ApiFailure
          ? e.message
          : 'Không gửi được bản ghi âm. Lượt thi chưa bị trừ, hãy thử lại.';
      setState(() => _errorMessage = message);
      showAppFeedback(context, message);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stage = _stage;
    final palette = assessmentToneColors(AssessmentSkillTone.emerald);

    return AiTutorScreenPolicy(
      visible: false,
      child: LookupScope.disabled(
        child: PopScope(
          canPop: !_uploading && !_recording,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && mounted) {
              showAppFeedback(
                context,
                _uploading
                    ? 'Đang tải bản thu âm lên, vui lòng chờ hoàn tất.'
                    : 'Vui lòng dừng ghi âm trước khi rời trang.',
              );
            }
          },
          child: Scaffold(
            backgroundColor: AppColors.grey25,
            body: Column(
              children: [
                AssessmentExamTopBar(
                  title: 'Đánh giá Speaking',
                  skill: 'SPEAKING',
                  onBack: () => Navigator.of(context).maybePop(),
                  trailing: stage == null
                      ? null
                      : AssessmentPillBadge(
                          label: 'Đạt ≥ ${stage.passThreshold}',
                          background: palette.badgeBg,
                          foreground: palette.accent,
                          borderColor: palette.badgeBorder,
                          fontSize: 11.5,
                        ),
                ),
                Expanded(
                  child: stage == null
                      ? const Center(child: CircularProgressIndicator())
                      : stage.isCompleted
                      ? _CompletedSpeakingView(
                          stage: stage,
                          onDone: () => Navigator.of(context).pop(true),
                        )
                      : _buildRecorderView(context, stage),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecorderView(BuildContext context, LevelUpStage stage) {
    final prompt = stage.speakingPrompt;
    if (prompt == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final int maxSeconds = prompt.maxDurationSeconds;
    final palette = assessmentToneColors(AssessmentSkillTone.emerald);
    final bool isProcessing =
        _polling || (stage.speakingProcessing && _errorMessage == null);

    return ListView(
      padding: AppSpacing.fromLTRB(
        AppSpacing.horizontal(context),
        16,
        AppSpacing.horizontal(context),
        MediaQuery.paddingOf(context).bottom + 24,
      ),
      children: [
        AssessmentSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AssessmentSkillIconBadge(skill: 'SPEAKING'),
                  AppSpacing.gapW12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Chủ đề nói tự do',
                          style: designText(
                            12,
                            weight: FontWeight.w700,
                            color: palette.accent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          prompt.title,
                          style: designHeading(
                            17.5,
                            color: AppColors.grey900,
                            height: 1.25,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              AppSpacing.gapH12,
              Text(
                prompt.text,
                style: AppTextStyles.body.copyWith(
                  fontSize: 15,
                  height: 1.55,
                  color: AppColors.grey800,
                ),
              ),
              if (prompt.hints.isNotEmpty) ...[
                AppSpacing.gapH12,
                Container(
                  width: double.infinity,
                  padding: AppSpacing.all12,
                  decoration: BoxDecoration(
                    color: AppColors.petrolBg,
                    borderRadius: AppRadius.cardSm,
                    border: AppBorders.solid(AppColors.petrolBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gợi ý ý tưởng',
                        style: designText(
                          12.5,
                          weight: FontWeight.w700,
                          color: AppColors.petrolInk,
                        ),
                      ),
                      AppSpacing.gapH6,
                      for (final hint in prompt.hints)
                        Padding(
                          padding: AppSpacing.bottom4,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Container(
                                  width: 5,
                                  height: 5,
                                  decoration: const BoxDecoration(
                                    color: AppColors.petrol,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              AppSpacing.gapW8,
                              Expanded(
                                child: Text(
                                  hint,
                                  style: AppTextStyles.body.copyWith(
                                    fontSize: 13.5,
                                    color: AppColors.grey800,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              AppSpacing.gapH12,
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  AssessmentPillBadge(
                    label: 'Đạt ≥ ${stage.passThreshold}/100',
                    background: AppColors.grey25,
                    foreground: AppColors.grey700,
                    borderColor: AppColors.grey100,
                    fontSize: 11.5,
                  ),
                  AssessmentPillBadge(
                    label: 'Sàn ≥ ${stage.floorThreshold}',
                    background: AppColors.grey25,
                    foreground: AppColors.grey700,
                    borderColor: AppColors.grey100,
                    fontSize: 11.5,
                  ),
                  AssessmentPillBadge(
                    label: 'Tối đa ${maxSeconds}s',
                    background: AppColors.grey25,
                    foreground: AppColors.grey700,
                    borderColor: AppColors.grey100,
                    fontSize: 11.5,
                  ),
                ],
              ),
            ],
          ),
        ),
        AppSpacing.gapH14,
        AssessmentSurfaceCard(
          padding: AppSpacing.all20,
          borderColor: _recording ? AppColors.error50 : AppColors.grey100,
          borderWidth: _recording ? 1.4 : 1.0,
          child: Column(
            children: [
              if (isProcessing) ...[
                AppSpacing.gapH8,
                const CircularProgressIndicator(color: AppColors.primary600),
                AppSpacing.gapH16,
                Text(
                  'Đang chấm điểm phát âm và nội dung...',
                  style: designHeading(16.5, color: AppColors.grey900),
                  textAlign: TextAlign.center,
                ),
                AppSpacing.gapH6,
                Text(
                  'AI đang phân tích độ trôi chảy, phát âm và sự bám sát chủ đề của bạn.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.grey600,
                    height: 1.4,
                  ),
                ),
                AppSpacing.gapH8,
              ] else ...[
                AssessmentPillBadge(
                  label: _recording
                      ? 'Đang thu âm'
                      : _audioPath != null
                      ? 'Đã ghi âm xong ($_seconds giây)'
                      : 'Sẵn sàng ghi âm',
                  background: _recording
                      ? AppColors.error0
                      : _audioPath != null
                      ? AppColors.success0
                      : palette.badgeBg,
                  foreground: _recording
                      ? AppColors.error200
                      : _audioPath != null
                      ? AppColors.success300
                      : palette.accent,
                  borderColor: _recording
                      ? AppColors.error35
                      : _audioPath != null
                      ? AppColors.primary200
                      : palette.badgeBorder,
                  icon: _recording
                      ? Icons.fiber_manual_record_rounded
                      : _audioPath != null
                      ? Icons.check_circle_rounded
                      : Icons.mic_none_rounded,
                ),
                AppSpacing.gapH12,
                Text(
                  '${_formatSeconds(_seconds)} / ${_formatSeconds(maxSeconds)}',
                  key: const Key('levelUpSpeakingTimer'),
                  style: designHeading(
                    28,
                    color: _recording ? AppColors.error200 : AppColors.grey900,
                    height: 1.1,
                  ).copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                AppSpacing.gapH14,
                Container(
                  height: 68,
                  width: double.infinity,
                  padding: AppSpacing.horizontal12,
                  decoration: BoxDecoration(
                    color: _recording ? AppColors.error5 : AppColors.grey25,
                    borderRadius: AppRadius.cardSm,
                    border: AppBorders.solid(
                      _recording ? AppColors.error25 : AppColors.grey100,
                    ),
                  ),
                  child: _recording
                      ? RecordingWaveform(amplitudes: _recorder.amplitudes)
                      : Center(
                          child: Text(
                            _audioPath != null
                                ? 'Bạn có thể nộp ngay hoặc ghi âm lại nếu chưa ưng ý.'
                                : 'Nhấn nút bên dưới để bắt đầu nói tự do',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 13,
                              color: AppColors.grey700,
                            ),
                          ),
                        ),
                ),
                AppSpacing.gapH16,
                SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: (!_recording && _audioPath != null)
                      ? OutlinedButton.icon(
                          key: const Key('levelUpSpeakingRecordBtn'),
                          onPressed: _uploading
                              ? null
                              : () => _toggleRecord(maxSeconds),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.grey900,
                            backgroundColor: AppColors.grey5,
                            side: AppBorders.side(AppColors.grey200),
                            shape: const StadiumBorder(),
                          ),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(
                            'Ghi âm lại',
                            style: designText(
                              14.5,
                              weight: FontWeight.w600,
                              color: AppColors.grey900,
                            ),
                          ),
                        )
                      : ElevatedButton.icon(
                          key: const Key('levelUpSpeakingRecordBtn'),
                          onPressed: _uploading
                              ? null
                              : () => _toggleRecord(maxSeconds),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _recording
                                ? AppColors.error200
                                : AppColors.grey900,
                            foregroundColor: AppColors.white,
                            elevation: 0,
                            shape: const StadiumBorder(),
                          ),
                          icon: Icon(
                            _recording
                                ? Icons.stop_rounded
                                : Icons.mic_rounded,
                            size: 20,
                          ),
                          label: Text(
                            _recording ? 'Dừng ghi âm' : 'Bắt đầu ghi âm',
                            style: AppTextStyles.button.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.white,
                            ),
                          ),
                        ),
                ),
                if (_audioPath != null && !_recording) ...[
                  AppSpacing.gapH10,
                  SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: ElevatedButton(
                      key: const Key('levelUpSpeakingSubmitBtn'),
                      onPressed: _uploading ? null : () => _submitAudio(prompt),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.grey900,
                        foregroundColor: AppColors.white,
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      child: _uploading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : Text(
                              'Nộp bài nói để chấm điểm',
                              style: AppTextStyles.button.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ],
              if (_errorMessage != null) ...[
                AppSpacing.gapH14,
                Container(
                  width: double.infinity,
                  padding: AppSpacing.all12,
                  decoration: BoxDecoration(
                    color: AppColors.error0,
                    borderRadius: AppRadius.cardSm,
                    border: AppBorders.solid(AppColors.error35),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 18,
                        color: AppColors.error200,
                      ),
                      AppSpacing.gapW8,
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: AppTextStyles.body.copyWith(
                            fontSize: 13.5,
                            color: AppColors.error300,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CompletedSpeakingView extends StatelessWidget {
  const _CompletedSpeakingView({required this.stage, required this.onDone});

  final LevelUpStage stage;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final bool passed = stage.passed == true;
    final summary = stage.resultSummary ?? const <String, dynamic>{};
    final String? transcript = summary['transcript']?.toString();
    final double? acoustic = (summary['acousticOverall'] as num?)?.toDouble();
    final double? contentOverall =
        (summary['contentOverall'] as num?)?.toDouble();
    final double score = stage.score ?? 0;

    return ListView(
      padding: AppSpacing.fromLTRB(
        AppSpacing.horizontal(context),
        20,
        AppSpacing.horizontal(context),
        MediaQuery.paddingOf(context).bottom + 24,
      ),
      children: [
        AssessmentSurfaceCard(
          padding: AppSpacing.all20,
          borderColor: passed ? AppColors.primary200 : AppColors.amber120,
          child: Column(
            children: [
              AssessmentScoreRing(
                progress: score / 100,
                centerPrimary: formatStageScore(stage.score),
                centerSecondary: '/ 100 điểm',
                size: 112,
                strokeWidth: 10,
                progressColor: passed
                    ? AppColors.primary700
                    : AppColors.amber500,
                trackColor: passed ? AppColors.mint150 : AppColors.warning25,
              ),
              AppSpacing.gapH14,
              Text(
                passed ? 'Speaking đạt chuẩn!' : 'Speaking chưa đạt chuẩn',
                textAlign: TextAlign.center,
                style: designHeading(20, color: AppColors.grey900),
              ),
              AppSpacing.gapH6,
              Text(
                'Điểm tổng: ${formatStageScore(stage.score)}/100',
                style: AppTextStyles.bodyStrong.copyWith(
                  color: AppColors.grey700,
                ),
              ),
              if (acoustic != null || contentOverall != null) ...[
                AppSpacing.gapH14,
                Row(
                  children: [
                    Expanded(
                      child: _SpeakingMetricTile(
                        label: 'Phát âm & trôi chảy',
                        value: acoustic != null
                            ? '${formatStageScore(acoustic)}/100'
                            : '—',
                      ),
                    ),
                    AppSpacing.gapW10,
                    Expanded(
                      child: _SpeakingMetricTile(
                        label: 'Nội dung',
                        value: contentOverall != null
                            ? '${formatStageScore(contentOverall)}/100'
                            : 'Không áp dụng',
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (transcript != null && transcript.trim().isNotEmpty) ...[
          AppSpacing.gapH14,
          AssessmentSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AssessmentSectionHeader(
                  icon: Icons.record_voice_over_rounded,
                  title: 'Nội dung nhận diện',
                  iconBg: AppColors.mint95,
                  iconFg: AppColors.primary700,
                ),
                AppSpacing.gapH12,
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 3,
                        decoration: const BoxDecoration(
                          color: AppColors.primary600,
                          borderRadius: AppRadius.pill,
                        ),
                      ),
                      AppSpacing.gapW10,
                      Expanded(
                        child: Text(
                          transcript,
                          style: AppTextStyles.body.copyWith(
                            height: 1.55,
                            color: AppColors.grey800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        AppSpacing.gapH16,
        SizedBox(
          height: 48,
          child: ElevatedButton(
            key: const Key('levelUpStageBackToHubBtn'),
            onPressed: onDone,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.grey900,
              foregroundColor: AppColors.white,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: Text(
              'Quay về bảng 4 chặng',
              style: AppTextStyles.button.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
          ),
        ),
        AppSpacing.gapH8,
        const ResultHomeButton(isSecondary: true),
      ],
    );
  }
}

class _SpeakingMetricTile extends StatelessWidget {
  const _SpeakingMetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.all12,
      decoration: BoxDecoration(
        color: AppColors.grey25,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.subtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: designText(11.5, color: AppColors.grey600),
          ),
          AppSpacing.gapH4,
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: designText(
              15,
              weight: FontWeight.w700,
              color: AppColors.grey900,
            ).copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
