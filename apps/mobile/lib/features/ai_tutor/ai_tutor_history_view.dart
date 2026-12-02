import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import 'ai_tutor_controller.dart';
import 'ai_tutor_models.dart';

class AiTutorHistoryView extends StatelessWidget {
  const AiTutorHistoryView({
    super.key,
    required this.sessions,
    required this.activeSessionId,
    required this.isSending,
    required this.onBack,
    required this.onClose,
    required this.onNewChat,
    required this.onSelectSession,
    required this.onDeleteSession,
    required this.onClearAll,
  });

  final List<TutorChatSession> sessions;
  final String? activeSessionId;
  final bool isSending;
  final VoidCallback onBack;
  final VoidCallback onClose;
  final VoidCallback onNewChat;
  final ValueChanged<String> onSelectSession;
  final Future<void> Function(String sessionId) onDeleteSession;
  final Future<void> Function() onClearAll;

  Future<void> _confirmDeleteSession(
    BuildContext context,
    TutorChatSession session,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.dialogRadius,
        ),
        title: Text(
          'Xóa đoạn chat?',
          style: designHeading(18, color: AppColors.grey900),
        ),
        content: Text(
          'Đoạn chat "${session.title}" sẽ bị xóa khỏi thiết bị này và không thể khôi phục.',
          style: designText(14, color: AppColors.grey700, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Hủy',
              style: designText(
                14,
                weight: FontWeight.w600,
                color: AppColors.grey700,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Xóa',
              style: designText(
                14,
                weight: FontWeight.w700,
                color: AppColors.error100,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await onDeleteSession(session.id);
    }
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.dialogRadius,
        ),
        title: Text(
          'Xóa toàn bộ lịch sử?',
          style: designHeading(18, color: AppColors.grey900),
        ),
        content: Text(
          'Toàn bộ ${sessions.length} đoạn chat lưu trên thiết bị này sẽ bị xóa vĩnh viễn.',
          style: designText(14, color: AppColors.grey700, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Hủy',
              style: designText(
                14,
                weight: FontWeight.w600,
                color: AppColors.grey700,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Xóa tất cả',
              style: designText(
                14,
                weight: FontWeight.w700,
                color: AppColors.error100,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await onClearAll();
    }
  }

  String _formatUpdatedAtVn(DateTime utcTime) {
    final vn = utcTime.toUtc().add(const Duration(hours: 7));
    final nowVn = DateTime.now().toUtc().add(const Duration(hours: 7));
    final hh = vn.hour.toString().padLeft(2, '0');
    final mm = vn.minute.toString().padLeft(2, '0');
    final isToday =
        vn.year == nowVn.year && vn.month == nowVn.month && vn.day == nowVn.day;
    if (isToday) {
      return 'Hôm nay · $hh:$mm';
    }
    final yesterdayVn = nowVn.subtract(const Duration(days: 1));
    final isYesterday =
        vn.year == yesterdayVn.year &&
        vn.month == yesterdayVn.month &&
        vn.day == yesterdayVn.day;
    if (isYesterday) {
      return 'Hôm qua · $hh:$mm';
    }
    final dd = vn.day.toString().padLeft(2, '0');
    final mo = vn.month.toString().padLeft(2, '0');
    return '$dd/$mo · $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Quay lại đoạn chat',
                onPressed: onBack,
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.grey800,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lịch sử hội thoại',
                      style: designHeading(16, color: AppColors.grey900),
                    ),
                    Text(
                      '${sessions.length}/${AiTutorController.maxStoredSessions} đoạn chat trên thiết bị',
                      style: designText(12, color: AppColors.grey600),
                    ),
                  ],
                ),
              ),
              if (sessions.isNotEmpty)
                TextButton(
                  onPressed: isSending ? null : () => _confirmClearAll(context),
                  child: Text(
                    'Xóa tất cả',
                    style: designText(
                      13,
                      weight: FontWeight.w600,
                      color: isSending ? AppColors.grey400 : AppColors.error100,
                    ),
                  ),
                ),
              IconButton(
                tooltip: 'Đóng',
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded, color: AppColors.grey700),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.grey200),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: CustomAppButton(
            text: 'Đoạn chat mới',
            icon: const Icon(Icons.add_comment_outlined, size: 18),
            onPressed: isSending ? null : onNewChat,
            fontSize: 15,
          ),
        ),
        Expanded(
          child: sessions.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: const BoxDecoration(
                            color: AppColors.primary50,
                            borderRadius: AppRadius.pill,
                          ),
                          child: const Icon(
                            Icons.history_rounded,
                            color: AppColors.primary700,
                            size: 28,
                          ),
                        ),
                        AppSpacing.gapMd,
                        Text(
                          'Chưa có lịch sử hội thoại',
                          style: designHeading(16, color: AppColors.grey900),
                          textAlign: TextAlign.center,
                        ),
                        AppSpacing.gapXs,
                        Text(
                          'Tối đa ${AiTutorController.maxStoredSessions} đoạn chat gần nhất sẽ được tự động lưu trên thiết bị này cho tài khoản hiện tại.',
                          style: designText(
                            13,
                            color: AppColors.grey600,
                            height: 1.45,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  itemCount: sessions.length,
                  separatorBuilder: (_, _) => AppSpacing.gapSm,
                  itemBuilder: (context, index) {
                    final session = sessions[index];
                    final isActive = session.id == activeSessionId;
                    final preview = session.previewText;
                    return Material(
                      color: AppColors.grey0,
                      borderRadius: AppRadius.cardRadius,
                      child: InkWell(
                        borderRadius: AppRadius.cardRadius,
                        onTap: isSending
                            ? null
                            : () => onSelectSession(session.id),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.sm,
                            AppSpacing.xs,
                            AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.primary25
                                : AppColors.grey0,
                            borderRadius: AppRadius.cardRadius,
                            border: Border.all(
                              color: isActive
                                  ? AppColors.primary300
                                  : AppColors.grey200,
                            ),
                            boxShadow: AppShadows.level1,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            session.title.isEmpty
                                                ? 'Đoạn chat mới'
                                                : session.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: designText(
                                              14,
                                              weight: FontWeight.w700,
                                              color: AppColors.grey900,
                                              height: 1.3,
                                            ),
                                          ),
                                        ),
                                        if (isActive) ...[
                                          AppSpacing.gapXs,
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppSpacing.sm,
                                              vertical: 2,
                                            ),
                                            decoration: const BoxDecoration(
                                              color: AppColors.primary100,
                                              borderRadius: AppRadius.pill,
                                            ),
                                            child: Text(
                                              'Đang mở',
                                              style: designText(
                                                11,
                                                weight: FontWeight.w700,
                                                color: AppColors.primary700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    if (preview.isNotEmpty) ...[
                                      AppSpacing.gapXs,
                                      Text(
                                        preview,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: designText(
                                          12,
                                          color: AppColors.grey700,
                                        ),
                                      ),
                                    ],
                                    AppSpacing.gapXs,
                                    Text(
                                      '${_formatUpdatedAtVn(session.updatedAtUtc)} · ${session.messages.length} tin nhắn',
                                      style: designText(
                                        11,
                                        color: AppColors.grey500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Xóa đoạn chat',
                                onPressed: isSending
                                    ? null
                                    : () => _confirmDeleteSession(
                                        context,
                                        session,
                                      ),
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: isSending
                                      ? AppColors.grey400
                                      : AppColors.grey600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
