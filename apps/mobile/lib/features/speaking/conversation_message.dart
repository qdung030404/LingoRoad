import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_media_image.dart';
import 'conversation_live_view.dart';

class ConversationMessage extends StatefulWidget {
  const ConversationMessage({
    super.key,
    required this.isUser,
    required this.text,
    this.translationVi,
    this.onTranslate,
    this.voiceName = 'standard',
    this.userAvatarUrl,
  });
  final bool isUser;
  final String text;
  final String? translationVi;
  final Future<String> Function()? onTranslate;
  final String voiceName;
  final String? userAvatarUrl;
  @override
  State<ConversationMessage> createState() => _ConversationMessageState();
}

class _ConversationMessageState extends State<ConversationMessage> {
  String? translated;
  bool loading = false, visible = false, failed = false;

  Future<void> toggle() async {
    if (loading) return;
    if (translated != null || widget.translationVi != null) {
      setState(() => visible = !visible);
      return;
    }
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final value = await widget.onTranslate!();
      if (mounted) {
        setState(() {
          translated = value;
          visible = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final user = widget.isUser;
      final userAvatarUrl = widget.userAvatarUrl?.trim() ?? '';
      const fallback = ConversationLiveIcon('user', size: 36);
      final avatar = user
          ? userAvatarUrl.isEmpty
                ? fallback
                : ClipOval(
                    child: Image.network(
                      userAvatarUrl,
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => fallback,
                    ),
                  )
          : LearningMediaImage(
              imageUrl: personaAvatarAsset(widget.voiceName),
              width: 36,
              height: 36,
              borderRadius: AppRadius.cardLgRadius,
            );
      final canLookup = LookupScope.maybeOf(context)?.canLookup == true;
      final textStyle = _messageStyle(
        14,
        user ? AppColors.primary900 : AppColors.grey900,
      );
      final message = canLookup
          ? ContextualLookupText.plain(
              widget.text,
              style: textStyle,
            )
          : SelectableText(
              widget.text,
              style: textStyle,
            );
      return Align(
        alignment: user ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: constraints.maxWidth * (user ? .65 : .95),
          ),
          margin: AppSpacing.bottom12,
          padding: AppSpacing.all11,
          decoration: BoxDecoration(
            color: user ? AppColors.primary25 : AppColors.grey0,
            border: AppBorders.solid(
              user ? AppColors.primary500 : AppColors.grey100,
            ),
            borderRadius: AppRadius.cardRadius,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (user) ...[
                Row(
                  children: [
                    avatar,
                    AppSpacing.gapW8,
                    Expanded(
                      child: Text(
                        context.tr('speaking.conversation.you'),
                        style: _messageStyle(
                          16,
                          AppColors.primary900,
                        ).copyWith(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
                AppSpacing.gapH12,
                message,
              ] else ...[
                Semantics(
                  label: 'Lingo',
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      avatar,
                      AppSpacing.gapW12,
                      Expanded(child: message),
                    ],
                  ),
                ),
                if (widget.onTranslate != null || widget.translationVi != null)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: AppSpacing.zero,
                      minimumSize: const Size(48, 40),
                      alignment: Alignment.centerLeft,
                      foregroundColor: AppColors.primary700,
                      textStyle: _messageStyle(12, AppColors.primary700),
                    ),
                    onPressed: loading ? null : toggle,
                    icon: loading
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const ConversationLiveIcon('translate', size: 20),
                    label: Text(
                      loading
                          ? context.tr('speaking.conversation.translating')
                          : failed
                          ? context.tr('speaking.conversation.retryTranslate')
                          : visible
                          ? context.tr('speaking.conversation.hideTranslation')
                          : context.tr('speaking.conversation.translateToVi'),
                    ),
                  ),
                if (failed)
                  Text(
                    context.tr('speaking.conversation.translateError'),
                    style: _messageStyle(12, AppColors.error300),
                  ),
                if (visible)
                  Container(
                    width: double.infinity,
                    padding: AppSpacing.top12,
                    decoration: const BoxDecoration(
                      border: Border(top: AppBorders.subtleSide),
                    ),
                    child: SelectableText(
                      translated ?? widget.translationVi ?? '',
                      style: _messageStyle(14, AppColors.grey800),
                    ),
                  ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

TextStyle _messageStyle(double size, Color color) =>
    designText(size, color: color, height: 1.5);
