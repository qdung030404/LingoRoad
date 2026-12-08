import 'dart:ui';

import 'package:flutter/material.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/figma_dropdown.dart';
import '../../shared/learning_media_image.dart';
import '../../core/api/api_client.dart';
import 'conversation_live_view.dart';
import 'speaking_repository.dart';

class ConversationSettingsDialog extends StatefulWidget {
  const ConversationSettingsDialog({
    super.key,
    required this.initial,
    this.onApplyLive,
  });

  final ConversationSettings initial;
  final Future<void> Function(ConversationSettings)? onApplyLive;

  @override
  State<ConversationSettingsDialog> createState() =>
      _ConversationSettingsDialogState();
}

class _ConversationSettingsDialogState
    extends State<ConversationSettingsDialog> {
  late var voice = widget.initial.voice;
  late var speechRate = widget.initial.speechRate;
  late var turnPause = widget.initial.turnPause;

  bool applying = false;
  String? error;
  bool get live => widget.onApplyLive != null;

  Future<void> confirm() async {
    final choice = ConversationSettings(
      voice: voice,
      speechRate: speechRate,
      turnPause: turnPause,
    );
    final applyLive = widget.onApplyLive;
    if (applyLive != null) {
      setState(() {
        applying = true;
        error = null;
      });
      try {
        await applyLive(choice);
      } catch (failure) {
        if (mounted) {
          setState(() {
            applying = false;
            error = failure is ApiFailure
                ? failure.message
                : 'Chưa cập nhật được cài đặt. Hãy thử lại.';
          });
        }
        return;
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop(choice);
  }

  @override
  Widget build(BuildContext context) => BackdropFilter(
    filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
    child: PopScope(
      canPop: !applying,
      child: Dialog(
        backgroundColor: AppColors.grey0,
        surfaceTintColor: AppColors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardSm),
        clipBehavior: Clip.antiAlias,
        insetPadding: AppSpacing.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.lg,
        ),
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: AppSpacing.fromLTRB(
                  AppSpacing.s12,
                  AppSpacing.s5,
                  AppSpacing.xs,
                  AppSpacing.s5,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Cài đặt trò chuyện',
                        style: designText(20, weight: FontWeight.w500),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng cài đặt',
                      onPressed: applying
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.grey100),
              Padding(
                padding: AppSpacing.fromLTRB(
                  AppSpacing.s12,
                  AppSpacing.s14,
                  AppSpacing.s12,
                  AppSpacing.s12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: AppSpacing.tilePadding,
                      decoration: const BoxDecoration(
                        color: AppColors.primary25,
                        borderRadius: AppRadius.cardSm,
                        border: AppBorders.primarySoft,
                      ),
                      child: Row(
                        children: [
                          LearningMediaImage(
                            key: ValueKey('persona-preview-${voice.name}'),
                            imageUrl: personaAvatarAsset(voice.name),
                            width: 44,
                            height: 44,
                            borderRadius: AppRadius.sheetMdRadius,
                            semanticLabel: switch (voice) {
                              ConversationVoice.ava => 'Nhân vật Ava',
                              ConversationVoice.brian => 'Nhân vật Brian',
                              ConversationVoice.standard => 'Nhân vật Lingo',
                            },
                          ),
                          AppSpacing.gapW12,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  switch (voice) {
                                    ConversationVoice.ava => 'Ava · Giọng nữ ấm áp',
                                    ConversationVoice.brian => 'Brian · Giọng nam rõ ràng',
                                    ConversationVoice.standard => 'Lingo · Gia sư mặc định',
                                  },
                                  style: designText(
                                    14,
                                    weight: FontWeight.w600,
                                    color: AppColors.grey900,
                                  ),
                                ),
                                AppSpacing.gapH2,
                                Text(
                                  switch (voice) {
                                    ConversationVoice.ava => 'Thân thiện, khích lệ và phản hồi tự nhiên.',
                                    ConversationVoice.brian => 'Nhịp nói điềm tĩnh, dễ theo dõi từng ý.',
                                    ConversationVoice.standard => 'Cân bằng tốc độ và ngữ điệu chuẩn.',
                                  },
                                  style: designText(
                                    12,
                                    color: AppColors.grey700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppSpacing.gapH12,
                    Tooltip(
                      message: live
                          ? 'Chỉ đổi giọng trước khi bắt đầu hội thoại'
                          : '',
                      child: _setting<ConversationVoice>(
                        label: 'Giọng của Lingo',
                        value: voice,
                        options: const {
                          ConversationVoice.standard: 'Mặc định',
                          ConversationVoice.ava: 'Ava (nữ)',
                          ConversationVoice.brian: 'Brian (nam)',
                        },
                        onChanged: live
                            ? null
                            : (value) => setState(() => voice = value),
                      ),
                    ),
                    AppSpacing.gapH24,
                    _setting<ConversationSpeechRate>(
                      label: 'Tốc độ nói',
                      value: speechRate,
                      options: const {
                        ConversationSpeechRate.slow: 'Chậm',
                        ConversationSpeechRate.normal: 'Bình thường',
                        ConversationSpeechRate.fast: 'Nhanh',
                      },
                      onChanged: applying
                          ? null
                          : (value) => speechRate = value,
                    ),
                    AppSpacing.gapH24,
                    _setting<ConversationTurnPause>(
                      label: 'Chờ bạn nói tiếp',
                      value: turnPause,
                      options: const {
                        ConversationTurnPause.normal: 'Bình thường',
                        ConversationTurnPause.long: 'Lâu hơn',
                      },
                      onChanged: applying ? null : (value) => turnPause = value,
                    ),
                    if (error != null) ...[
                      AppSpacing.gapH12,
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          error!,
                          style: designText(14, color: AppColors.error300),
                        ),
                      ),
                    ],
                    AppSpacing.gapH24,
                    FilledButton(
                      style: conversationPrimaryAction(16),
                      onPressed: applying ? null : confirm,
                      child: Text(applying ? 'Đang cập nhật…' : 'Lưu cài đặt'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _setting<T extends Enum>({
    required String label,
    required T value,
    required Map<T, String> options,
    required ValueChanged<T>? onChanged,
  }) => FigmaDropdown(
    label: label,
    items: {
      for (final option in options.entries) option.key.name: option.value,
    },
    value: value.name,
    onChanged: onChanged == null
        ? null
        : (key) => onChanged(
            options.keys.firstWhere((option) => option.name == key),
          ),
  );
}
