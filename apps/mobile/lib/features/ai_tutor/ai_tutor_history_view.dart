import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../vocabulary/vocabulary_controller.dart';
import 'ai_tutor_brand_avatar.dart';
import 'ai_tutor_controller.dart';
import 'ai_tutor_models.dart';
import 'ai_tutor_rich_text.dart';

class AiTutorHistoryView extends StatefulWidget {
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
    this.bookmarks = const <TutorBookmarkItem>[],
    this.onRemoveBookmark,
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
  final List<TutorBookmarkItem> bookmarks;
  final Future<void> Function(String messageKey)? onRemoveBookmark;

  @override
  State<AiTutorHistoryView> createState() => _AiTutorHistoryViewState();
}

class _AiTutorHistoryViewState extends State<AiTutorHistoryView> {
  static const Color _activeSessionBackground = Color(0xFFF1FAF4);
  bool _showingBookmarks = false;

  List<TutorChatSession> get sessions => widget.sessions;
  String? get activeSessionId => widget.activeSessionId;
  bool get isSending => widget.isSending;
  VoidCallback get onBack => widget.onBack;
  VoidCallback get onClose => widget.onClose;
  VoidCallback get onNewChat => widget.onNewChat;
  ValueChanged<String> get onSelectSession => widget.onSelectSession;
  Future<void> Function(String sessionId) get onDeleteSession =>
      widget.onDeleteSession;
  Future<void> Function() get onClearAll => widget.onClearAll;

  Future<void> _confirmDeleteSession(
    BuildContext context,
    TutorChatSession session,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.grey0,
        surfaceTintColor: Colors.transparent,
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
        backgroundColor: AppColors.grey0,
        surfaceTintColor: Colors.transparent,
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
        const Padding(
          padding: EdgeInsets.only(top: 10, bottom: 2),
          child: Center(
            child: SizedBox(
              width: 36,
              height: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.grey300,
                  borderRadius: AppRadius.pill,
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            6,
            AppSpacing.xs,
            8,
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Quay lại đoạn chat',
                visualDensity: VisualDensity.compact,
                onPressed: onBack,
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.grey800,
                ),
              ),
              const AiTutorBrandAvatar(size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lịch sử hội thoại',
                      style: designHeading(17, color: AppColors.grey900),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${sessions.length}/${AiTutorController.maxStoredSessions} đoạn chat trên thiết bị',
                      style: designText(12, color: AppColors.grey600),
                    ),
                  ],
                ),
              ),
              if (sessions.isNotEmpty && !_showingBookmarks)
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
                visualDensity: VisualDensity.compact,
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded, color: AppColors.grey700),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            10,
          ),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppColors.grey100,
              borderRadius: AppRadius.pill,
            ),
            child: Row(
              children: [
                Expanded(
                  child: _HistoryTabPill(
                    key: const Key('aiTutorHistorySessionsTab'),
                    label: 'Đoạn chat (${sessions.length})',
                    icon: Icons.history_rounded,
                    selected: !_showingBookmarks,
                    onTap: () => setState(() => _showingBookmarks = false),
                  ),
                ),
                Expanded(
                  child: _HistoryTabPill(
                    key: const Key('aiTutorHistoryBookmarksTab'),
                    label: 'Sổ tay ghim (${widget.bookmarks.length})',
                    icon: Icons.bookmark_outline_rounded,
                    selected: _showingBookmarks,
                    onTap: () => setState(() => _showingBookmarks = true),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1, color: AppColors.grey200),
        if (!_showingBookmarks)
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
              borderRadius: AppRadius.pill,
              onPressed: isSending ? null : onNewChat,
              fontSize: 15,
            ),
          ),
        Expanded(
          child: _showingBookmarks
              ? _buildBookmarksPane()
              : sessions.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AiTutorBrandAvatar(size: 60, showHeroRing: true),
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
                      color: isActive
                          ? _activeSessionBackground
                          : AppColors.grey0,
                      borderRadius: AppRadius.cardRadius,
                      child: InkWell(
                        borderRadius: AppRadius.cardRadius,
                        onTap: isSending
                            ? null
                            : () => onSelectSession(session.id),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(
                            12,
                            11,
                            6,
                            11,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.cardRadius,
                            border: Border.all(
                              color: isActive
                                  ? AppColors.primary300
                                  : AppColors.grey200,
                              width: isActive ? 1.2 : 1.0,
                            ),
                            boxShadow: AppShadows.level1,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                margin: const EdgeInsets.only(top: 1),
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? AppColors.primary25
                                      : AppColors.grey25,
                                  borderRadius: AppRadius.tagRadius,
                                ),
                                child: Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 16,
                                  color: isActive
                                      ? AppColors.primary700
                                      : AppColors.grey600,
                                ),
                              ),
                              const SizedBox(width: 10),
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

  Widget _buildBookmarksPane() {
    final items = widget.bookmarks;
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.primary25,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.bookmark_add_outlined,
                  size: 26,
                  color: AppColors.primary700,
                ),
              ),
              AppSpacing.gapMd,
              Text(
                'Sổ tay AI chưa có mục ghim',
                style: designHeading(16, color: AppColors.grey900),
                textAlign: TextAlign.center,
              ),
              AppSpacing.gapXs,
              Text(
                'Bấm nút "Ghim" dưới câu trả lời của AI để lưu vĩnh viễn công thức ngữ pháp, từ vựng hoặc mẫu câu hay.',
                style: designText(13, color: AppColors.grey600, height: 1.45),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: items.length,
      separatorBuilder: (_, _) => AppSpacing.gapSm,
      itemBuilder: (context, index) {
        final bm = items[index];
        return Container(
          key: ValueKey('aiTutorBookmarkCard_${bm.messageKey}'),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.grey0,
            borderRadius: AppRadius.cardRadius,
            border: Border.all(color: AppColors.grey200),
            boxShadow: AppShadows.level1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.bookmark_rounded,
                    size: 16,
                    color: AppColors.primary700,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      bm.sessionTitle.isEmpty
                          ? 'Ghi chú đã ghim'
                          : bm.sessionTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: designText(
                        12.5,
                        weight: FontWeight.w700,
                        color: AppColors.primary700,
                      ),
                    ),
                  ),
                  Text(
                    _formatUpdatedAtVn(bm.createdAtUtc),
                    style: designText(11, color: AppColors.grey500),
                  ),
                  if (widget.onRemoveBookmark != null)
                    IconButton(
                      key: ValueKey('aiTutorUnpin_${bm.messageKey}'),
                      tooltip: 'Bỏ ghim',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => widget.onRemoveBookmark!(bm.messageKey),
                      icon: const Icon(
                        Icons.bookmark_remove_outlined,
                        size: 18,
                        color: AppColors.grey600,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              LookupScope(
                enabled: false,
                child: AiTutorRichMessageBody(
                  text: bm.noteText,
                  baseStyle: designText(
                    13.5,
                    color: AppColors.grey900,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HistoryTabPill extends StatelessWidget {
  const _HistoryTabPill({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.grey0 : Colors.transparent,
      borderRadius: AppRadius.pill,
      child: InkWell(
        borderRadius: AppRadius.pill,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? AppColors.primary700 : AppColors.grey600,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    12.5,
                    weight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.grey900 : AppColors.grey700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AiTutorPickOrCreateDeckDialog extends StatefulWidget {
  const AiTutorPickOrCreateDeckDialog({
    super.key,
    required this.vocabulary,
    required this.onError,
  });

  final VocabularyController vocabulary;
  final ValueChanged<String> onError;

  @override
  State<AiTutorPickOrCreateDeckDialog> createState() =>
      _AiTutorPickOrCreateDeckDialogState();
}

class _AiTutorPickOrCreateDeckDialogState
    extends State<AiTutorPickOrCreateDeckDialog> {
  static const String _defaultDeckName = 'Từ vựng LingoRoad';
  static final OutlineInputBorder _border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: AppColors.grey200),
  );
  static final OutlineInputBorder _focusedBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: AppColors.primary500, width: 1.5),
  );

  final TextEditingController _nameController = TextEditingController();
  bool _creating = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleCreateDeck() async {
    if (_creating) return;
    final customName = _nameController.text.trim();
    final targetName = customName.isEmpty ? _defaultDeckName : customName;

    setState(() => _creating = true);
    try {
      final created = await widget.vocabulary.createDeck(targetName);
      await widget.vocabulary.loadDecks();
      if (!mounted) return;
      final decks = widget.vocabulary.decks;
      if (decks.isEmpty) {
        Navigator.of(context).pop();
        widget.onError('Không tải được bộ từ vựng vừa tạo. Vui lòng thử lại.');
        return;
      }
      final createdId = created['id']?.toString();
      final target = decks.firstWhere(
        (d) =>
            (createdId != null && d.id == createdId) ||
            d.name.trim().toLowerCase() == targetName.toLowerCase(),
        orElse: () => decks.first,
      );
      Navigator.of(context).pop(target);
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      widget.onError(widget.vocabulary.message(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final decks = widget.vocabulary.decks;
    return AlertDialog(
      backgroundColor: AppColors.grey0,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.dialogRadius),
      title: Text(
        'Chọn bộ từ vựng để lưu',
        style: designHeading(18, color: AppColors.grey900),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (decks.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Bạn chưa có bộ từ vựng riêng nào. Hãy tạo nhanh bộ mới bên dưới nhé.',
                    style: designText(
                      13.5,
                      color: AppColors.grey700,
                      height: 1.45,
                    ),
                  ),
                )
              else ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: decks.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final deck = decks[index];
                      return Material(
                        color: AppColors.grey25,
                        borderRadius: AppRadius.cardSm,
                        child: InkWell(
                          borderRadius: AppRadius.cardSm,
                          onTap: _creating
                              ? null
                              : () => Navigator.of(context).pop(deck),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.cardSm,
                              border: Border.all(color: AppColors.grey100),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        deck.name,
                                        style: designText(
                                          14.5,
                                          weight: FontWeight.w600,
                                          color: AppColors.grey900,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${deck.totalWords} từ',
                                        style: designText(
                                          12,
                                          color: AppColors.grey600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.grey500,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: AppColors.grey100),
                ),
              ],
              TextField(
                key: const Key('aiTutorNewDeckInput'),
                controller: _nameController,
                enabled: !_creating,
                maxLength: 60,
                style: designText(13.5, color: AppColors.grey900),
                decoration: InputDecoration(
                  hintText: 'Tên bộ mới (mặc định: $_defaultDeckName)',
                  hintStyle: designText(13, color: AppColors.grey500),
                  counterText: '',
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.grey25,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  border: _border,
                  enabledBorder: _border,
                  focusedBorder: _focusedBorder,
                ),
              ),
              const SizedBox(height: 10),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _nameController,
                builder: (context, value, _) {
                  final custom = value.text.trim();
                  final label = custom.isEmpty ? _defaultDeckName : custom;
                  return CustomAppButton(
                    key: const Key('aiTutorCreateNewDeckButton'),
                    text: 'Tạo bộ mới: $label',
                    icon: const Icon(Icons.add_rounded, size: 18),
                    isLoading: _creating,
                    borderRadius: AppRadius.pill,
                    fontSize: 14,
                    onPressed: _creating ? null : _handleCreateDeck,
                  );
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _creating ? null : () => Navigator.of(context).pop(),
          child: Text(
            'Hủy',
            style: designText(
              14,
              weight: FontWeight.w600,
              color: AppColors.grey700,
            ),
          ),
        ),
      ],
    );
  }
}
