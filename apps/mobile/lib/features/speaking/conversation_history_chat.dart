import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/contextual_lookup_text.dart';
import 'conversation_message.dart';
import 'speaking_controller.dart';
import 'speaking_repository.dart';

class ConversationHistoryChat extends StatefulWidget {
  const ConversationHistoryChat({
    super.key,
    required this.controller,
    required this.id,
  });
  final SpeakingController controller;
  final String id;
  @override
  State<ConversationHistoryChat> createState() =>
      _ConversationHistoryChatState();
}

class _ConversationHistoryChatState extends State<ConversationHistoryChat> {
  Future<Json>? transcript;
  bool expanded = false;
  Timer? identityWatch;
  @override
  void initState() {
    super.initState();
    identityWatch = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!widget.controller.active) {
        identityWatch?.cancel();
        if (mounted) {
          setState(() {
            expanded = false;
            transcript = null;
          });
        }
      }
    });
  }

  Future<Json> load() async {
    try {
      if (!widget.controller.active) return {'loadError': true};
      final result = await widget.controller.repository.conversationTranscript(
        widget.id,
      );
      if (!widget.controller.active) return {'loadError': true};
      return result;
    } catch (_) {
      return {'loadError': true};
    }
  }

  @override
  void dispose() {
    identityWatch?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.controller.active) return const SizedBox.shrink();
    final shape = RoundedRectangleBorder(
      borderRadius: AppRadius.cardRadius,
      side: AppBorders.side(AppColors.slate120),
    );
    return LookupScope(
      enabled: true,
      defaultSource: 'speaking',
      vocabulary: widget.controller.vocabulary,
      child: Material(
        color: AppColors.white,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          key: const Key('conversation-chat-history'),
          shape: shape,
          collapsedShape: shape,
          tilePadding: AppSpacing.screenPadding,
          childrenPadding: AppSpacing.fromLTRB(
            AppSpacing.s12,
            AppSpacing.xs,
            AppSpacing.s12,
            AppSpacing.s12,
          ),
          leading: const Icon(Icons.forum_outlined, color: AppColors.emeraldPine),
          title: Text(
            'Lịch sử chat',
            style: AppTextStyles.custom(
              size: AppTextSizes.xl,
              weight: FontWeight.w600,
            ),
          ),
          onExpansionChanged: (value) => setState(() {
            expanded = value;
            if (value) transcript ??= load();
          }),
          children: [
            if (expanded)
              FutureBuilder<Json>(
                future: transcript,
                builder: (context, snapshot) {
                  if (snapshot.hasError || snapshot.data?['loadError'] == true) {
                    return Column(
                      children: [
                        const Text('Chưa tải được lời thoại.'),
                        TextButton(
                          onPressed: () => setState(() {
                            transcript = load();
                          }),
                          child: const Text('Tải lại lời thoại'),
                        ),
                      ],
                    );
                  }
                  if (!snapshot.hasData) {
                    return Padding(
                      padding: AppSpacing.allLg,
                      child: SizedBox(
                        width: AppSpacing.lg,
                        height: AppSpacing.lg,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  }
                  final turns = speakingItems(snapshot.data!['items']);
                  final voice = snapshot.data!['voice']?.toString() ?? 'standard';
                  if (turns.isEmpty) {
                    return const Padding(
                      padding: AppSpacing.allMd,
                      child: Text('Phiên này chưa ghi nhận lượt nói nào.'),
                    );
                  }
                  return Column(
                    children: [
                      for (final (index, turn) in turns.indexed)
                        ConversationMessage(
                          key: ValueKey(
                            turn['id'] ?? turn['providerItemId'] ?? 'turn-$index',
                          ),
                          isUser: turn['role'] == 'USER',
                          userAvatarUrl: widget.controller.profileAvatarUrl
                              ?.call(),
                          voiceName: voice,
                          text: turn['transcript']?.toString() ?? '',
                          translationVi: turn['translationVi'] as String?,
                          onTranslate: turn['role'] == 'USER'
                              ? null
                              : () {
                                  if (!widget.controller.active) {
                                    throw const ApiFailure(
                                      'Phiên đăng nhập đã thay đổi.',
                                    );
                                  }
                                  return widget.controller.repository
                                      .translateConversationTurn(
                                        widget.id,
                                        turn['providerItemId'].toString(),
                                      );
                                },
                        ),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
