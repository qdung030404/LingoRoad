import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import '../learning/learning_widgets.dart';
import 'speaking_controller.dart';
import 'speaking_history_list.dart';
import 'speaking_repository.dart';
import 'speaking_review_widgets.dart';
import 'voice_conversation_page.dart';
import 'conversation_history_chat.dart';
import 'conversation_assessment.dart';

class VoiceConversationsPage extends StatefulWidget {
  const VoiceConversationsPage({
    super.key,
    required this.controller,
    this.historyOnly = false,
    this.kind,
    this.historyTitle,
  });
  final bool historyOnly;
  final SpeakingController controller;
  final String? kind;
  final String? historyTitle;
  @override
  State<VoiceConversationsPage> createState() => _VoiceConversationsPageState();
}

class _VoiceConversationsPageState extends State<VoiceConversationsPage> {
  late Future<Json> topics;
  bool viewingHistory = false;
  SpeakingRepository get repository => widget.controller.repository;

  Future<Json> loadTopics() => repository.conversationTopics().catchError(
    (Object _) => <String, dynamic>{'loadError': true},
  );

  @override
  void initState() {
    super.initState();
    if (!widget.historyOnly) topics = loadTopics();
  }

  void reload() {
    final request = loadTopics();
    setState(() {
      topics = request;
    });
  }

  Future<void> openTopic(Json item) async {
    if (!widget.controller.active) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            VoiceConversationPage(controller: widget.controller, topic: item),
      ),
    );
    if (mounted && widget.controller.active) reload();
  }

  @override
  Widget build(BuildContext context) => widget.historyOnly || viewingHistory
      ? SpeakingHistoryList(
          title: widget.historyTitle ?? context.tr('speaking.voice.historyTitle'),
          emptyMessage: widget.kind == 'ROLEPLAY'
              ? context.tr('speaking.voice.emptyRoleplay')
              : context.tr('speaking.voice.emptyConversation'),
          errorMessage: context.tr('speaking.voice.loadError'),
          active: () => widget.controller.active,
          loadPage: (cursor) => widget.kind == null
              ? repository.conversations(cursor: cursor)
              : repository.conversationsForKind(
                  cursor: cursor,
                  kind: widget.kind,
                ),
          hide: (ids) async {
            await repository.hideConversationHistory(ids);
            unawaited(
              widget.controller.conversationRecordings.deleteBatch(
                widget.controller.accountId,
                ids,
              ),
            );
          },
          onBack: widget.historyOnly
              ? null
              : () => setState(() => viewingHistory = false),
          describe: (item) {
            final status = item['status']?.toString();
            return SpeakingHistoryEntry(
              id: item['id'] as String,
              title: _conversationTopicTitle(item),
              date: item['createdAt']?.toString(),
              canHide: status == 'ENDED' || status == 'INTERRUPTED',
              details: [
                conversationStatus(status),
                ?conversationGradeStatus(item['assessmentStatus']),
              ],
            );
          },
          open: (id) async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ConversationHistoryDetail(
                  controller: widget.controller,
                  id: id,
                ),
              ),
            );
          },
        )
      : Scaffold(
          appBar: AppBar(
            title: Text(context.tr('speaking.voice.aiConversationTitle')),
            actions: [
              IconButton(
                tooltip: context.tr('speaking.voice.historyTitle'),
                icon: const Icon(Icons.history),
                onPressed: () => setState(() => viewingHistory = true),
              ),
            ],
          ),
          body: buildTopics(),
        );

  Widget buildTopics() => FutureBuilder<Json>(
    future: topics,
    builder: (context, snapshot) {
      if (!widget.controller.active) {
        return Center(child: Text(context.tr('errors.api.sessionChanged')));
      }
      if (snapshot.hasError || snapshot.data?['loadError'] == true) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.tr('speaking.voice.loadError')),
              TextButton(
                onPressed: reload,
                child: Text(context.tr('common.actions.retry')),
              ),
            ],
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final data = snapshot.data!;
      return ListView(
        padding: AppSpacing.allMd,
        children: [
          learningHeading(
            context.tr('speaking.voice.promptTitle'),
            size: 24,
          ),
          AppSpacing.gapH8,
          learningBody(context.tr('speaking.voice.promptSubtitle')),
          AppSpacing.gapH16,
          if (data['enabled'] != true)
            Text(context.tr('speaking.voice.pausedNotice')),
          for (final item in speakingItems(data['items']))
            Padding(
              padding: AppSpacing.bottom12,
              child: FigmaCard(
                padding: AppSpacing.zero,
                child: Material(
                  color: AppColors.transparent,
                  borderRadius: AppRadius.cardRadius,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    key: ValueKey('conversation-topic-${item['id']}'),
                    contentPadding: AppSpacing.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    title: Text(
                      item['title']?.toString() ?? item['text'].toString(),
                      style: designHeading(18),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.grey800,
                    ),
                    onTap: () => openTopic(item),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

String conversationStatus(String? status) => switch (status) {
  'CREATED' => AppLocalizations.current.tr('speaking.voice.statusCreated'),
  'CONNECTING' => AppLocalizations.current.tr('speaking.voice.statusConnecting'),
  'ACTIVE' => AppLocalizations.current.tr('speaking.voice.statusActive'),
  'ENDED' => AppLocalizations.current.tr('speaking.voice.statusEnded'),
  'INTERRUPTED' => AppLocalizations.current.tr(
    'speaking.voice.statusInterrupted',
  ),
  _ => AppLocalizations.current.tr('speaking.voice.statusUpdating'),
};

String? conversationGradeStatus(Object? status) => switch (status) {
  'UNASSESSED' => AppLocalizations.current.tr('speaking.voice.gradeUnassessed'),
  'PROCESSING' => AppLocalizations.current.tr('speaking.voice.gradeProcessing'),
  'READY' => AppLocalizations.current.tr('speaking.voice.gradeReady'),
  'PARTIAL' => AppLocalizations.current.tr('speaking.voice.gradePartial'),
  'FAILED' => AppLocalizations.current.tr('speaking.voice.gradeFailed'),
  'UNKNOWN' => AppLocalizations.current.tr('speaking.voice.gradeUnknown'),
  _ => null,
};

String _conversationTopicTitle(Json conversation) {
  final topic = conversation['topicSnapshot'];
  if (topic is Map) {
    for (final key in ['title', 'text']) {
      final value = topic[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
  }
  return AppLocalizations.current.tr('speaking.voice.defaultTopicTitle');
}

class ConversationHistoryDetail extends StatefulWidget {
  const ConversationHistoryDetail({
    super.key,
    required this.controller,
    required this.id,
  });
  final SpeakingController controller;
  final String id;
  @override
  State<ConversationHistoryDetail> createState() =>
      _ConversationHistoryDetailState();
}

class _ConversationHistoryDetailState extends State<ConversationHistoryDetail> {
  late Future<Json> detail;
  late final recording = widget.controller.conversationRecordings.read(
    widget.controller.accountId,
    widget.id,
  );
  @override
  void initState() {
    super.initState();
    detail = widget.controller.repository.conversationSummary(widget.id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        context.tr('speaking.voice.reviewTitle'),
        style: designHeading(18),
      ),
    ),
    body: FutureBuilder<Json>(
      future: detail,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(() {
                detail = widget.controller.repository.conversationSummary(
                  widget.id,
                );
              }),
              child: Text(context.tr('speaking.voice.reloadConversation')),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final row = snapshot.data!;
        final turns = speakingItems(row['turns']);
        final status = row['status']?.toString();
        final header = SpeakingReviewHeader(
          title: _conversationTopicTitle(row),
          icon: Icons.forum_outlined,
          statusLabel: conversationStatus(status),
          dateLabel: formatSpeakingHistoryDate(row['createdAt']?.toString()),
          completed: status == 'ENDED',
        );
        final chat = ConversationHistoryChat(
          controller: widget.controller,
          id: widget.id,
        );
        if (['ENDED', 'INTERRUPTED'].contains(row['status']) &&
            (row['hasUserTurns'] == true ||
                turns.any((turn) => turn['role'] == 'USER'))) {
          return ConversationAssessment(
            controller: widget.controller,
            conversation: row,
            reviewRecording: recording,
            fullPage: true,
            resultHeader: header,
            resultFooter: Padding(
              padding: AppSpacing.only(top: AppSpacing.lg),
              child: chat,
            ),
          );
        }
        return ListView(
          padding: AppSpacing.allMd,
          children: [
            header,
            if (['CREATED', 'CONNECTING', 'ACTIVE'].contains(row['status']))
              TextButton(
                onPressed: () async {
                  if (!widget.controller.active) return;
                  try {
                    final updated = await widget.controller.repository
                        .finishConversation(widget.id);
                    if (mounted) setState(() => detail = Future.value(updated));
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            context.tr('speaking.voice.finishError'),
                          ),
                        ),
                      );
                    }
                  }
                },
                child: Text(context.tr('speaking.voice.endOpenSession')),
              ),
            chat,
          ],
        );
      },
    ),
  );
}
