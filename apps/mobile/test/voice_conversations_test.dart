import 'package:mobile/features/speaking/speaking_repository.dart'
    show ConversationSettings;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/speaking/conversation_assessment.dart';
import 'package:mobile/features/speaking/conversation_live_view.dart';
import 'package:mobile/features/speaking/conversation_message.dart';
import 'package:mobile/features/speaking/conversation_settings_dialog.dart';
import 'package:mobile/features/speaking/roleplay_pages.dart';
import 'package:mobile/features/speaking/speaking_controller.dart';
import 'package:mobile/features/speaking/voice_conversations_page.dart';
import 'package:mobile/shared/figma_dropdown.dart';
import 'package:mobile/shared/learning_media_image.dart';
import 'speaking_workflow_test.dart' show FakeSpeakingRepository, FakeRecorder;

class ConversationRepository extends FakeSpeakingRepository {
  bool available = true;
  bool offlineHistory = false;
  bool includeSecond = false;
  final hidden = <String>{};
  int preparationCalls = 0, createCalls = 0;
  @override
  Future<Json> conversationTopic(String id) async {
    preparationCalls++;
    return {
      'id': id,
      'text': 'Topic 0',
      'enabled': available,
      'hints': ['What is your name?'],
      'preparation': {
        'goal': 'Giới thiệu bản thân.',
        'vocabulary': [
          {
            'word': 'hometown',
            'meaningVi': 'quê quán',
            'example': 'My hometown is Hanoi.',
          },
        ],
        'phrases': [
          {'text': 'My name is Linh.', 'meaningVi': 'Tôi tên là Linh.'},
        ],
      },
    };
  }

  @override
  Future<Json> createConversation(
    String topicId,
    String requestId, {
    ConversationSettings? settings,
  }) async {
    createCalls++;
    return {};
  }

  @override
  Future<Json> conversationTopics() async => {
    'enabled': available,
    'items': [
      for (var i = 0; i < 6; i++)
        {
          'id': 'topic-$i',
          'text': 'Topic $i',
          'hints': ['What is your name?'],
        },
    ],
  };
  @override
  Future<Json> conversations({String? cursor}) async {
    if (offlineHistory) throw const ApiFailure('offline');
    return {
      'items': [
        if (!hidden.contains('session'))
          {
            'id': 'session',
            'topicSnapshot': {'text': 'My family'},
            'status': 'ENDED',
          },
        if (includeSecond && !hidden.contains('second'))
          {
            'id': 'second',
            'topicSnapshot': {'text': 'School trip'},
            'status': 'INTERRUPTED',
          },
      ],
    };
  }

  @override
  Future<void> hideConversationHistory(List<String> ids) async {
    hidden.addAll(ids);
  }

  @override
  Future<Json> conversation(String id) async => {
    'id': id,
    'topicSnapshot': {'text': 'My family'},
    'status': 'ENDED',
    'turns': [
      {'role': 'ASSISTANT', 'transcript': 'Tell me about your family.'},
      {'role': 'USER', 'transcript': 'I live with my parents.'},
    ],
  };

  final List<Json> customScenarios = [];

  @override
  Future<Json> roleplayScenarios() async => {
    'enabled': available,
    'items': [
      ...customScenarios,
      {
        'id': 'rp-1',
        'code': 'roleplay-1',
        'title': 'Gặp một người bạn mới',
        'imageUrl': '/media/learning/v1/images/scene-greetings.jpg',
        'badgeLabel': 'Khởi đầu',
        'cefrLevel': 'A1',
        'totalTasks': 3,
        'bestCompletedTasks': 0,
        'attemptCount': 0,
      },
      {
        'id': 'rp-2',
        'code': 'roleplay-2',
        'title': 'Tại một quán hamburger',
        'imageUrl': '/media/learning/v1/images/picture-street-food.jpg',
        'cefrLevel': 'A1',
        'totalTasks': 3,
        'bestCompletedTasks': 2,
        'attemptCount': 1,
      },
      {
        'id': 'rp-12',
        'code': 'roleplay-12',
        'title': 'Đàm phán hợp đồng đối tác chiến lược',
        'imageUrl': '/media/learning/v1/images/roleplay-negotiation.png',
        'cefrLevel': 'C2',
        'totalTasks': 3,
        'bestCompletedTasks': 0,
        'attemptCount': 0,
      },
    ],
  };

  @override
  Future<Json> createCustomRoleplay({
    required String prompt,
    String? learnerRole,
    String? aiRole,
    String cefrLevel = 'B1',
    String defaultVoice = 'ava',
  }) async {
    final created = <String, dynamic>{
      'id': 'rp-custom-1',
      'code': 'roleplay-custom-test1',
      'title': 'Phỏng vấn Frontend Dev',
      'text': prompt,
      'enabled': available,
      'isCustom': true,
      'iconKey': 'interview',
      'cefrLevel': cefrLevel,
      'defaultVoice': defaultVoice,
      'conversationKind': 'ROLEPLAY',
      'totalTasks': 3,
      'bestCompletedTasks': 0,
      'attemptCount': 0,
      'completedTaskIds': const <String>[],
      'roleplay': {
        'isCustom': true,
        'cefrLevel': cefrLevel,
        'situationVi': 'Bạn đang phỏng vấn vị trí Frontend Developer.',
        'goalVi': 'Trình bày kinh nghiệm dự án thực tế',
        'goalEn': 'Present real-world frontend experience',
        'tasks': [
          {
            'id': 'task-1',
            'titleVi': 'Giới thiệu kinh nghiệm nổi bật',
            'titleEn': 'Introduce key experience',
          },
          {
            'id': 'task-2',
            'titleVi': 'Giải thích tối ưu giao diện',
            'titleEn': 'Explain UI optimization',
          },
          {
            'id': 'task-3',
            'titleVi': 'Đặt câu hỏi cho nhà tuyển dụng',
            'titleEn': 'Ask the interviewer a question',
          },
        ],
      },
      'preparation': {
        'phrases': [
          {
            'text': 'I built reusable UI components in Flutter.',
            'meaningVi': 'Tôi đã xây dựng các component tái sử dụng bằng Flutter.',
          },
        ],
        'vocabulary': [
          {
            'word': 'scalability',
            'meaningVi': 'khả năng mở rộng',
            'example': 'We designed for scalability.',
          },
        ],
      },
    };
    customScenarios.insert(0, created);
    return created;
  }

  @override
  Future<Json> roleplayScenario(String id) async {
    for (final c in customScenarios) {
      if (c['id'] == id) return c;
    }
    return {
      'id': id,
      'code': 'roleplay-1',
    'title': 'Gặp một người bạn mới',
    'text': 'Meet a new friend at Amy’s birthday party.',
    'enabled': available,
    'conversationKind': 'ROLEPLAY',
    'defaultVoice': 'ava',
    'completedTaskIds': const ['task-1'],
    'roleplay': {
      'situationVi':
          'Bạn của bạn là Amy đã mời bạn đến dự tiệc sinh nhật ở San Francisco.',
      'goalVi': 'Trò chuyện thân mật với người bạn mới của bạn',
      'goalEn': 'Have a casual conversation with your new friend',
      'tasks': [
        {
          'id': 'task-1',
          'titleVi': 'Hỏi người bạn mới của bạn một câu hỏi',
          'titleEn': 'Ask your new friend a question',
        },
        {
          'id': 'task-2',
          'titleVi': 'Trò chuyện về quê hương của bạn',
          'titleEn': 'Chat about your hometown',
        },
        {
          'id': 'task-3',
          'titleVi': 'Đề xuất một hoạt động du lịch thú vị ở quê hương của bạn',
          'titleEn': 'Suggest a fun tourist activity in your hometown',
        },
      ],
    },
    'preparation': {
      'phrases': [
        {
          'text': 'It is really nice to meet you! How do you know Amy?',
          'meaningVi': 'Rất vui được gặp bạn! Bạn quen Amy như thế nào vậy?',
        },
      ],
      'vocabulary': [
        {
          'word': 'hometown',
          'meaningVi': 'quê hương',
          'example': 'My hometown is Da Nang.',
        },
      ],
    },
  };
  }
}

void main() {
  testWidgets('roleplay task sheet updates while it is open', (tester) async {
    final completed = ValueNotifier<Set<String>>({'task-2'});
    addTearDown(completed.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showRoleplayTasksSheet(
                context,
                tasks: const [
                  {'id': 'task-1', 'titleVi': 'Hỏi bạn mới'},
                  {'id': 'task-2', 'titleVi': 'Nói về quê hương'},
                  {'id': 'task-3', 'titleVi': 'Gợi ý du lịch'},
                ],
                completedTasks: completed,
              ),
              child: const Text('Mở nhiệm vụ'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở nhiệm vụ'));
    await tester.pumpAndSettle();
    expect(find.text('Nhiệm vụ trong cuộc gọi (1/3)'), findsOneWidget);
    completed.value = <String>{};
    await tester.pumpAndSettle();
    expect(find.text('Nhiệm vụ trong cuộc gọi (0/3)'), findsOneWidget);
    completed.value = {'task-1', 'task-2', 'task-3'};
    await tester.pumpAndSettle();
    expect(find.text('Nhiệm vụ trong cuộc gọi (3/3)'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  Future<SpeakingController> open(
    WidgetTester tester,
    ConversationRepository repository,
  ) async {
    final controller = SpeakingController(
      repository: repository,
      recorder: FakeRecorder('unused'),
      accountId: 'test-account',
      isCurrent: () => true,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: VoiceConversationsPage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  testWidgets(
    'six topics and persisted conversation are accessible without starting a call',
    (tester) async {
      final controller = await open(tester, ConversationRepository());
      expect(find.text('Topic 0'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Topic 5'), 200);
      await tester.pumpAndSettle();
      expect(find.text('Topic 5'), findsOneWidget);
      await tester.tap(find.byTooltip('Lịch sử hội thoại'));
      await tester.pumpAndSettle();
      expect(find.text('My family'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('speaking-history-session')));
      await tester.pumpAndSettle();
      expect(find.text('I live with my parents.'), findsNothing);
      await tester.ensureVisible(find.text('Lịch sử chat'));
      await tester.tap(find.text('Lịch sử chat'));
      await tester.pumpAndSettle();
      expect(find.text('I live with my parents.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    },
  );

  testWidgets('history remains readable while new conversations are disabled', (
    tester,
  ) async {
    final repository = ConversationRepository()..available = false;
    final controller = await open(tester, repository);
    await tester.tap(find.text('Topic 0'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Bắt đầu hội thoại'),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Lịch sử hội thoại'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('speaking-history-session')),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets(
    'conversation history uses the same right slot and confirms a batch',
    (tester) async {
      final repository = ConversationRepository()..includeSecond = true;
      final controller = await open(tester, repository);
      await tester.tap(find.byTooltip('Lịch sử hội thoại'));
      await tester.pumpAndSettle();
      final trash = find.byTooltip('Chọn lượt để xóa');
      final position = tester.getCenter(trash);
      await tester.tap(trash);
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.byTooltip('Thoát chế độ chọn')), position);
      for (final id in ['session', 'second']) {
        await tester.tap(find.byKey(ValueKey('speaking-history-select-$id')));
      }
      await tester.pumpAndSettle();
      expect(find.text('Đã chọn 2 lượt'), findsOneWidget);
      await tester.tap(find.text('Xóa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect(repository.hidden, isEmpty);
      expect(find.text('Đã chọn 2 lượt'), findsOneWidget);
      await tester.tap(find.text('Xóa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xóa 2 lượt'));
      await tester.pumpAndSettle();
      expect(repository.hidden, {'session', 'second'});
      expect(find.text('Chưa có phiên hội thoại nào.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    },
  );

  testWidgets('topic names open guidance on demand without allocating a call', (
    tester,
  ) async {
    final repository = ConversationRepository();
    final controller = await open(tester, repository);
    expect(find.text('What is your name?'), findsNothing);
    expect(find.text('Chọn chủ đề'), findsNothing);
    expect(repository.preparationCalls, 0);
    await tester.tap(find.text('Topic 0'));
    await tester.pumpAndSettle();
    expect(find.text('Chuẩn bị hội thoại'), findsOneWidget);
    expect(find.text('hometown'), findsOneWidget);
    expect(find.text('Bắt đầu hội thoại'), findsOneWidget);
    expect(repository.preparationCalls, 1);
    expect(repository.createCalls, 0);

    // Entering Topic AI Conversation shows the Support sheet with collapsible dropdown cards
    await tester.tap(find.text('Bắt đầu hội thoại'));
    await tester.pumpAndSettle();
    expect(find.text('Hội thoại AI'), findsOneWidget);
    expect(find.text('Hỗ trợ'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('roleplay-live-support-button')));
    await tester.pumpAndSettle();
    expect(find.text('Hỗ trợ · Topic 0'), findsOneWidget);
    expect(find.text('Từ vựng gợi ý'), findsOneWidget);
    expect(find.text('Mẫu câu thông dụng'), findsOneWidget);
    expect(find.text('Câu hỏi có thể gặp'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    expect(repository.createCalls, 0);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    controller.dispose();
  });

  testWidgets(
    'background history failure is handled while topics are visible',
    (tester) async {
      final controller = await open(
        tester,
        ConversationRepository()..offlineHistory = true,
      );
      expect(find.text('Topic 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Lịch sử hội thoại'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa tải được hội thoại.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );

  testWidgets(
    'conversation preparation shows hero illustration and settings swaps persona avatar',
    (tester) async {
      final repository = ConversationRepository();
      final controller = await open(tester, repository);
      await tester.tap(find.text('Topic 0'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('conversation-prep-hero-image')),
        findsOneWidget,
      );
      expect(find.text('hometown'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<ConversationSettings>(
                  context: context,
                  builder: (_) => const ConversationSettingsDialog(
                    initial: ConversationSettings(),
                  ),
                ),
                child: const Text('Mở cài đặt nhân vật'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mở cài đặt nhân vật'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('persona-preview-standard')),
        findsOneWidget,
      );
      await tester.tap(find.byType(FigmaDropdown).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ava (nữ)').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('persona-preview-ava')), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Column(
              children: const [
                ConversationCallHeader(
                  topic: 'My family',
                  topicImageUrl:
                      '/media/learning/v1/images/topic-my-family.jpg',
                  voiceName: 'brian',
                  status: 'Sẵn sàng',
                  seconds: 12,
                  active: true,
                ),
                Expanded(child: ConversationWelcome(voiceName: 'brian')),
                ConversationMessage(
                  isUser: false,
                  voiceName: 'brian',
                  text: 'Tell me about your hobby.',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LearningMediaImage), findsNWidgets(4));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );

  testWidgets(
    'roleplay 2-column grid, briefing tasks, phrasebook sheet, live toolbar, and task results work end to end',
    (tester) async {
      final repository = ConversationRepository();
      final controller = SpeakingController(
        repository: repository,
        recorder: FakeRecorder('unused'),
        accountId: 'test-account',
        isCurrent: () => true,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: RoleplayCataloguePage(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      // Emerald hero header + 2-column catalogue cards + badges
      expect(find.text('CHẾ ĐỘ NHẬP VAI AI'), findsOneWidget);
      expect(find.text('Chọn tình huống để hóa thân'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('roleplay-history-button')),
        findsOneWidget,
      );
      expect(find.text('Gặp một người bạn mới'), findsOneWidget);
      expect(find.text('KHỞI ĐẦU'), findsOneWidget);
      expect(find.text('Tại một quán hamburger'), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);

      // Filter by C2 level and reset back to ALL
      await tester.tap(find.byKey(const ValueKey('roleplay-filter-C2')));
      await tester.pumpAndSettle();
      expect(
        find.text('Đàm phán hợp đồng đối tác chiến lược'),
        findsOneWidget,
      );
      expect(find.text('Gặp một người bạn mới'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('roleplay-filter-ALL')));
      await tester.pumpAndSettle();

      // Create custom AI scenario via full-width pill CTA and verify briefing opens directly
      expect(find.text('Tạo tình huống mới'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('roleplay-create-custom-cta')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('custom-roleplay-prompt-input')),
        'Phỏng vấn vị trí Frontend Developer tại công ty quốc tế',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('custom-roleplay-cefr-C1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('custom-roleplay-cefr-C1')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('custom-roleplay-submit-button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('TÌNH HUỐNG TỰ TẠO · C1'), findsOneWidget);
      expect(find.text('Phỏng vấn Frontend Dev'), findsOneWidget);
      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pumpAndSettle();
      expect(find.text('TỰ TẠO · C1'), findsOneWidget);

      // Open scenario briefing (unified ConversationPreparation layout + sticky bottom sheet CTA)
      await tester.ensureVisible(
        find.byKey(const ValueKey('roleplay-card-roleplay-1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('roleplay-card-roleplay-1')));
      await tester.pumpAndSettle();
      expect(find.text('Tình huống'), findsOneWidget);
      expect(find.text('Mục tiêu'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('roleplay-briefing-history-button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('roleplay-bottom-action-sheet')),
        findsOneWidget,
      );
      expect(
        find.text('Have a casual conversation with your new friend'),
        findsOneWidget,
      );
      expect(
        find.text('Hỏi người bạn mới của bạn một câu hỏi'),
        findsOneWidget,
      );
      expect(find.text('Học liệu chủ đề'), findsOneWidget);

      // Expand collapsible "Mẫu câu thông dụng" section just like standard topics
      await tester.scrollUntilVisible(find.text('Mẫu câu thông dụng'), 180);
      await tester.tap(find.text('Mẫu câu thông dụng'));
      await tester.pumpAndSettle();
      expect(
        find.text('It is really nice to meet you! How do you know Amy?'),
        findsOneWidget,
      );

      // Sticky bottom CTA remains visible & tappable even after scrolling down
      await tester.tap(find.byKey(const ValueKey('roleplay-start-button')));
      await tester.pumpAndSettle();
      expect(find.text('Nhập vai AI'), findsOneWidget);
      expect(find.text('Nhiệm vụ 0/3'), findsOneWidget);
      expect(find.text('Bắt đầu nhập vai'), findsOneWidget);

      // Open live support sheet with outer-style dropdown cards during call view
      expect(find.text('Hỗ trợ'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('roleplay-live-support-button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tình huống & Mục tiêu'), findsOneWidget);
      expect(find.text('Từ vựng gợi ý'), findsOneWidget);
      expect(find.text('Mẫu câu thông dụng'), findsOneWidget);
      await tester.tap(find.text('Mẫu câu thông dụng'));
      await tester.pumpAndSettle();
      expect(
        find.text('It is really nice to meet you! How do you know Amy?'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Đóng'));
      await tester.pumpAndSettle();

      // Open live tasks sheet during call view
      await tester.tap(
        find.byKey(const ValueKey('roleplay-live-tasks-button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nhiệm vụ trong cuộc gọi (0/3)'), findsOneWidget);
      await tester.tap(find.byTooltip('Đóng'));
      await tester.pumpAndSettle();

      // Reset navigator tree before mounting standalone assessment view
      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      // Render post-call roleplay assessment with taskResults
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ConversationAssessment(
              controller: controller,
              fullPage: true,
              conversation: {
                'id': 'rp-conv-1',
                'status': 'ENDED',
                'assessmentStatus': 'READY',
                'topicSnapshot': {'conversationKind': 'ROLEPLAY'},
                'assessment': {
                  'schemaVersion': 2,
                  'pronunciation': {
                    'overall': 84.0,
                    'accuracy': 85.0,
                    'fluency': 83.0,
                    'prosody': 84.0,
                  },
                  'content': {
                    'status': 'succeeded',
                    'overall': 86.0,
                    'vocabulary': 84.0,
                    'grammar': 86.0,
                    'topic': 88.0,
                    'strengths': ['Phản xạ tự nhiên đúng vai'],
                    'improvements': const [],
                    'taskResults': [
                      {
                        'id': 'task-1',
                        'titleVi': 'Hỏi người bạn mới của bạn một câu hỏi',
                        'titleEn': 'Ask your new friend a question',
                        'completed': true,
                        'quote': 'How do you know Amy?',
                        'feedbackVi': 'Bạn đã chủ động đặt câu hỏi làm quen.',
                      },
                      {
                        'id': 'task-2',
                        'titleVi': 'Trò chuyện về quê hương của bạn',
                        'titleEn': 'Chat about your hometown',
                        'completed': false,
                        'quote': null,
                        'feedbackVi': 'Hãy chia sẻ thêm về nơi bạn lớn lên.',
                      },
                    ],
                  },
                  'turns': const [],
                },
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Nhiệm vụ tình huống (1/2)'),
        200,
      );
      expect(find.text('Nhiệm vụ tình huống (1/2)'), findsOneWidget);
      expect(find.text('“How do you know Amy?”'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );
}
