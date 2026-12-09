part of 'voice_conversation_page.dart';

extension _VoiceConversationViews on _VoiceConversationPageState {
  Widget _buildConversationContent(BuildContext context) {
    if (preparing) {
      return ConversationPreparation(
        controller: widget.controller,
        topicId: widget.topic['id'] as String,
        onStart: (topic) {
          if (!widget.controller.active || connecting || ending) return;
          _setState(() {
            preparedTopic = topic;
            preparing = false;
          });
        },
      );
    }
    final canStart = widget.controller.active && !ending && !settingsOpen;
    final ended = !connected && !connecting && conversationId != null;
    final hasReply =
        hasPersistedUserTurns || turns.any((turn) => turn['isUser'] == true);
    return LookupScope(
      enabled: !(connected || connecting),
      defaultSource: 'speaking',
      vocabulary: widget.controller.vocabulary,
      child: Scaffold(
      backgroundColor: AppColors.grey25,
      appBar: AppBar(
        centerTitle: true,
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const ConversationLiveIcon('back'),
        ),
        actions: [
          IconButton(
            tooltip: context.tr('speaking.settings.title'),
            icon: ConversationLiveIcon(
              'settings',
              color: canStart && !connecting && (connected || requestId == null)
                  ? null
                  : AppColors.grey500,
            ),
            onPressed:
                canStart && !connecting && (connected || requestId == null)
                ? openSettings
                : null,
          ),
        ],
        title: Text(
          _isRoleplay
              ? context.tr('speaking.voice.roleplayTitle')
              : context.tr('speaking.voice.aiConversationTitle'),
          style: designText(18, weight: FontWeight.w500),
        ),
        backgroundColor: AppColors.grey25,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConversationCallHeader(
              topic:
                  (preparedTopic ?? widget.topic)['title']?.toString() ??
                  (preparedTopic ?? widget.topic)['text']?.toString() ??
                  context.tr('speaking.voice.aiConversationTitle'),
              topicImageUrl:
                  ((preparedTopic ?? widget.topic)['imageUrl'] ??
                          (preparedTopic?['preparation'] is Map
                              ? (preparedTopic!['preparation']
                                    as Map)['sceneImageUrl']
                              : null))
                      ?.toString(),
              voiceName: settings.voice.name,
              seconds: seconds,
              status: recording
                  ? context.tr('speaking.voice.recordingStatus')
                  : status,
              active: connected && !ending,
            ),
            RoleplayLiveToolbar(
              completedCount: _isRoleplay ? completedTaskIds.length : 0,
              totalCount: _isRoleplay ? _roleplayTasks.length : 0,
              onOpenTasks: _isRoleplay && _roleplayTasks.isNotEmpty
                  ? () => showRoleplayTasksSheet(
                      context,
                      tasks: _roleplayTasks,
                      completedIds: completedTaskIds,
                    )
                  : null,
              onOpenSupport: () => showRoleplaySupportSheet(
                context,
                controller: widget.controller,
                title:
                    _activeTopic['title']?.toString() ??
                    _activeTopic['text']?.toString() ??
                    (_isRoleplay
                        ? context.tr('speaking.voice.roleplayTitle')
                        : context.tr('speaking.voice.aiConversationTitle')),
                preparation: _roleplayPreparation,
                roleplay: _isRoleplay ? _roleplayConfig : const {},
                questions: _isRoleplay
                    ? const []
                    : (_activeTopic['hints'] as List? ?? const []),
                loadTopicFallback:
                    _roleplayPreparation.isEmpty && _activeTopic['id'] is String
                    ? () => (_isRoleplay
                          ? repository.roleplayScenario(
                              _activeTopic['id'] as String,
                            )
                          : repository.conversationTopic(
                              _activeTopic['id'] as String,
                            ))
                    : null,
                lookupEnabled: !(connected || connecting),
              ),
            ),
            Expanded(
              child: turns.isEmpty
                  ? ConversationWelcome(
                      voiceName: settings.voice.name,
                      isRoleplay: _isRoleplay,
                      goalText: _roleplayConfig['goalVi']?.toString(),
                    )
                  : ConversationTimeline(
                      revision: turns.map((turn) => turn['itemId']).join('|'),
                      children: [
                        for (final turn in turns)
                          ConversationMessage(
                            key: ValueKey(turn['itemId']),
                            isUser: turn['isUser'] as bool,
                            userAvatarUrl: widget.controller.profileAvatarUrl
                                ?.call(),
                            voiceName: settings.voice.name,
                            text: turn['text'] as String,
                            onTranslate: turn['isUser'] == true
                                ? null
                                : () {
                                    if (!widget.controller.active ||
                                        conversationId == null) {
                                      throw ApiFailure(
                                        AppLocalizations.current.tr(
                                          'errors.api.sessionChanged',
                                        ),
                                      );
                                    }
                                    return repository.translateConversationTurn(
                                      conversationId!,
                                      turn['itemId'] as String,
                                    );
                                  },
                          ),
                      ],
                    ),
            ),
            if (ended)
              Padding(
                padding: AppSpacing.fromLTRB(
                  AppSpacing.s12,
                  AppSpacing.s12,
                  AppSpacing.s12,
                  AppSpacing.xs,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (hasReply)
                      FilledButton(
                        style: conversationPrimaryAction(18),
                        onPressed: canStart && !openingAssessment
                            ? showAssessment
                            : null,
                        child: Text(
                          openingAssessment
                              ? context.tr('speaking.voice.openingResult')
                              : context.tr(
                                  'speaking.conversation.gradeConversation',
                                ),
                        ),
                      ),
                    TextButton(
                      onPressed: ending || openingAssessment
                          ? null
                          : returnToTalk,
                      child: Text(context.tr('speaking.voice.returnToTalk')),
                    ),
                  ],
                ),
              )
            else
              ConversationCallActions(
                connected: connected,
                recording: recording,
                engaged: connected || connecting,
                amplitudes: amplitudes,
                draft: drafts.isEmpty ? '' : drafts.values.last,
                onToggleMic: ending ? null : toggleRecording,
                onAction: !canStart
                    ? null
                    : connected
                    ? confirmEnd
                    : connecting
                    ? end
                    : start,
                actionLabel: ending
                    ? context.tr('speaking.voice.endingBtn')
                    : connecting
                    ? context.tr('speaking.voice.disconnectBtn')
                    : connected
                    ? context.tr('speaking.voice.endBtn')
                    : (_isRoleplay
                          ? context.tr('speaking.roleplay.startRoleplay')
                          : context.tr('speaking.prep.startConversation')),
              ),
          ],
        ),
      ),
      ),
    );
  }
}
