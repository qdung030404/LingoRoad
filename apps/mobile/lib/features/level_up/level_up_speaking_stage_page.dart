import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/app_feedback.dart';
import '../../shared/contextual_lookup_text.dart';
import '../ai_tutor/ai_tutor_overlay_host.dart';
import '../speaking/recording_waveform.dart';
import '../speaking/speaking_recorder.dart';
import '../speaking/speaking_repository.dart';
import 'level_up_controller.dart';
import 'level_up_models.dart';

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
        final msg = AppLocalizations.current.tr('level_up.speaking.pollTimeout');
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
              AppLocalizations.current.tr('level_up.speaking.pollBusy');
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
          _errorMessage = AppLocalizations.current.tr(
            'level_up.speaking.micPermissionMissing',
          );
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
        setState(
          () => _errorMessage = AppLocalizations.current.tr(
            'level_up.speaking.recorderStartFailed',
          ),
        );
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
        _errorMessage = AppLocalizations.current.tr(
          'level_up.speaking.recorderSaveFailed',
        );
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
        throw ApiFailure(
          AppLocalizations.current.tr(
            'level_up.speaking.createSubmissionFailed',
          ),
        );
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
              AppLocalizations.current.tr('level_up.speaking.aiOverloaded');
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
          : AppLocalizations.current.tr('level_up.speaking.uploadFailed');
      setState(() => _errorMessage = message);
      showAppFeedback(context, message);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stage = _stage;
    return AiTutorScreenPolicy(
      visible: false,
      child: LookupScope.disabled(
        child: PopScope(
          canPop: !_uploading && !_recording,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && mounted) {
          showAppFeedback(
            context,
            context.tr(
              _uploading
                  ? 'level_up.speaking.uploadingWait'
                  : 'level_up.speaking.stopBeforeLeave',
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(
          backgroundColor: AppColors.surfaceLight,
          surfaceTintColor: AppColors.surfaceLight,
          elevation: 0,
          title: Text(
            context.tr('level_up.speaking.title'),
            style: AppTextStyles.heading2,
          ),
        ),
        body: SafeArea(
          child: stage == null
              ? const Center(child: CircularProgressIndicator())
              : stage.isCompleted
              ? _CompletedSpeakingView(
                  stage: stage,
                  onDone: () => Navigator.of(context).pop(true),
                )
              : _buildRecorderView(context, stage),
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
    final maxSeconds = prompt.maxDurationSeconds;

    return ListView(
      padding: AppSpacing.screenHorizontal(context).add(AppSpacing.vertical16),
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: AppRadius.cardRadius,
            border: AppBorders.hairline(),
            boxShadow: AppShadows.level1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(prompt.title, style: AppTextStyles.heading2),
              AppSpacing.gapSm,
              Text(
                prompt.text,
                style: AppTextStyles.body.copyWith(color: AppColors.grey800),
              ),
              if (prompt.hints.isNotEmpty) ...[
                AppSpacing.gapMd,
                Text(
                  context.tr('level_up.speaking.hintsLabel'),
                  style: AppTextStyles.bodyStrong,
                ),
                AppSpacing.gapXs,
                for (final hint in prompt.hints)
                  Padding(
                    padding: AppSpacing.bottom4,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('• ', style: AppTextStyles.body),
                        Expanded(
                          child: Text(
                            hint,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.grey700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              AppSpacing.gapSm,
              Text(
                context.tr(
                  'level_up.speaking.criteria',
                  args: <String, Object?>{
                    'pass': stage.passThreshold,
                    'floor': stage.floorThreshold,
                    'maxSeconds': maxSeconds,
                  },
                ),
                style: AppTextStyles.caption.copyWith(color: AppColors.grey700),
              ),
            ],
          ),
        ),
        AppSpacing.gapMd,
        Container(
          padding: AppSpacing.allLg,
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: AppRadius.cardRadius,
            border: AppBorders.hairline(),
            boxShadow: AppShadows.level1,
          ),
          child: Column(
            children: [
              if (_polling ||
                  (stage.speakingProcessing && _errorMessage == null)) ...[
                const CircularProgressIndicator(color: AppColors.primary600),
                AppSpacing.gapMd,
                Text(
                  context.tr('level_up.speaking.grading'),
                  style: AppTextStyles.bodyStrong,
                  textAlign: TextAlign.center,
                ),
              ] else ...[
                Text(
                  '${_formatSeconds(_seconds)} / ${_formatSeconds(maxSeconds)}',
                  key: const Key('levelUpSpeakingTimer'),
                  style: AppTextStyles.heading1.copyWith(
                    color: _recording ? AppColors.error200 : AppColors.grey900,
                  ),
                ),
                AppSpacing.gapMd,
                SizedBox(
                  height: AppSpacing.xxl,
                  width: double.infinity,
                  child: _recording
                      ? RecordingWaveform(amplitudes: _recorder.amplitudes)
                      : Center(
                          child: Text(
                            _audioPath != null
                                ? context.tr(
                                    'level_up.speaking.recordedSeconds',
                                    args: <String, Object?>{'seconds': _seconds},
                                  )
                                : context.tr('level_up.speaking.tapToStart'),
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.grey700,
                            ),
                          ),
                        ),
                ),
                AppSpacing.gapLg,
                CustomAppButton(
                  key: const Key('levelUpSpeakingRecordBtn'),
                  text: context.tr(
                    _recording
                        ? 'level_up.speaking.stopRecording'
                        : (_audioPath != null
                              ? 'level_up.speaking.reRecord'
                              : 'level_up.speaking.startRecording'),
                  ),
                  isSecondary: !_recording && _audioPath != null,
                  onPressed:
                      _uploading ? null : () => _toggleRecord(maxSeconds),
                ),
                if (_audioPath != null && !_recording) ...[
                  AppSpacing.gapSm,
                  CustomAppButton(
                    key: const Key('levelUpSpeakingSubmitBtn'),
                    text: context.tr('level_up.speaking.submitSpeaking'),
                    isLoading: _uploading,
                    onPressed: () => _submitAudio(prompt),
                  ),
                ],
              ],
              if (_errorMessage != null) ...[
                AppSpacing.gapMd,
                Container(
                  width: double.infinity,
                  padding: AppSpacing.allMd,
                  decoration: BoxDecoration(
                    color: AppColors.error0,
                    borderRadius: AppRadius.cardSm,
                    border: AppBorders.solid(AppColors.error50),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.error300,
                    ),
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
  const _CompletedSpeakingView({
    required this.stage,
    required this.onDone,
  });

  final LevelUpStage stage;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final passed = stage.passed == true;
    final summary = stage.resultSummary ?? const <String, dynamic>{};
    final transcript = summary['transcript']?.toString();
    final acoustic = (summary['acousticOverall'] as num?)?.toDouble();
    final contentOverall = (summary['contentOverall'] as num?)?.toDouble();

    return ListView(
      padding: AppSpacing.screenHorizontal(context).add(AppSpacing.vertical16),
      children: [
        Container(
          padding: AppSpacing.allLg,
          decoration: BoxDecoration(
            color: passed ? AppColors.success0 : AppColors.warning0,
            borderRadius: AppRadius.cardRadius,
            border: AppBorders.solid(
              passed ? AppColors.primary300 : AppColors.warning200,
            ),
          ),
          child: Column(
            children: [
              Text(
                context.tr(
                  passed
                      ? 'level_up.speaking.passedTitle'
                      : 'level_up.speaking.failedTitle',
                ),
                style: AppTextStyles.heading2,
              ),
              AppSpacing.gapSm,
              Text(
                context.tr(
                  'level_up.speaking.overallScore',
                  args: <String, Object?>{'score': formatStageScore(stage.score)},
                ),
                style: AppTextStyles.bodyStrong,
              ),
              if (acoustic != null || contentOverall != null) ...[
                AppSpacing.gapXs,
                Text(
                  context.tr(
                    'level_up.speaking.breakdown',
                    args: <String, Object?>{
                      'acoustic': acoustic != null
                          ? formatStageScore(acoustic)
                          : '—',
                      'content': contentOverall != null
                          ? formatStageScore(contentOverall)
                          : context.tr('level_up.speaking.notApplicable'),
                    },
                  ),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption.copyWith(color: AppColors.grey800),
                ),
              ],
            ],
          ),
        ),
        if (transcript != null && transcript.trim().isNotEmpty) ...[
          AppSpacing.gapMd,
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: AppRadius.cardRadius,
              border: AppBorders.hairline(),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('level_up.speaking.transcriptLabel'),
                  style: AppTextStyles.bodyStrong,
                ),
                AppSpacing.gapXs,
                Text(transcript, style: AppTextStyles.body),
              ],
            ),
          ),
        ],
        AppSpacing.gapLg,
        CustomAppButton(
          key: const Key('levelUpStageBackToHubBtn'),
          text: context.tr('level_up.mcq.backToHub'),
          onPressed: onDone,
        ),
      ],
    );
  }
}
