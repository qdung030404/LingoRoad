import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_colors.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_brand_avatar.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_controller.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_models.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_repository.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_rich_text.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_sheet.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_sheet_widgets.dart';
import 'package:mobile/features/vocabulary/vocabulary_controller.dart';
import 'package:mobile/features/vocabulary/vocabulary_repository.dart';
import 'package:mobile/shared/contextual_lookup_text.dart';
import 'package:mobile/shared/figma_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RedesignTutorRepository implements AiTutorRepository {
  int remainingQuota = 18;
  int dailyLimit = 20;
  String nextStatus = 'ok';
  String nextReplyVi =
      'Thì hiện tại hoàn thành diễn tả hành động kéo dài đến hiện tại:\n'
      '`S + have/has + V3/ed + O`\n'
      '- She has lived in Hanoi for five years.\n'
      '- They have finished their homework.';
  TutorVocabCard? nextVocabCard;
  Completer<TutorChatResult>? pendingChat;
  final List<String> sentMessages = [];
  final List<String?> sentQuickActions = [];

  @override
  Future<TutorSuggestionsResult> fetchSuggestions() async =>
      TutorSuggestionsResult(
        currentCefr: 'B1',
        remainingDailyQuota: remainingQuota,
        dailyLimit: dailyLimit,
        suggestions: const [
          TutorSuggestion(
            id: 'review_yesterday',
            label: 'Ôn bài hôm qua',
            prompt: 'Kiểm tra bài hôm qua',
            quickAction: 'REVIEW_YESTERDAY',
          ),
          TutorSuggestion(
            id: 'lesson_recommend',
            label: 'Hôm nay nên học gì?',
            prompt: 'Hôm nay học gì?',
            quickAction: 'LESSON_RECOMMEND',
          ),
          TutorSuggestion(
            id: 'vocab_explain',
            label: 'Giải thích từ vựng',
            prompt: 'Giải thích từ vựng',
            quickAction: 'VOCAB_EXPLAIN',
          ),
          TutorSuggestion(
            id: 'practice_prompt',
            label: 'Tạo đề Viết / Nói',
            prompt: 'Tạo đề luyện Viết hoặc Nói',
            quickAction: 'PRACTICE_PROMPT',
          ),
        ],
      );

  @override
  Future<TutorChatResult> sendMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
  }) async {
    sentMessages.add(message);
    sentQuickActions.add(quickAction);
    if (pendingChat != null) {
      return pendingChat!.future;
    }
    remainingQuota = (remainingQuota - 1).clamp(0, dailyLimit);
    return TutorChatResult(
      status: nextStatus,
      replyVi: nextReplyVi,
      remainingDailyQuota: remainingQuota,
      vocabCard: nextVocabCard,
    );
  }

  @override
  Future<Map<String, dynamic>> scoreReadAloud({
    required String filePath,
    required String promptText,
  }) async => {
    'overall': 90,
    'accuracy': 92,
    'fluency': 88,
    'completeness': 90,
  };
}

class _FakeDeckVocabularyRepository implements VocabularyRepository {
  final List<Json> decks = [
    {
      'id': 'deck-existing-1',
      'name': 'Từ vựng Bài đọc',
      'systemKey': 'reading',
      'version': 1,
      'totalWords': 12,
      'rememberedWords': 4,
      'needsReviewWords': 8,
    },
    {
      'id': 'deck-existing-2',
      'name': 'IELTS Academic',
      'version': 1,
      'totalWords': 25,
      'rememberedWords': 10,
      'needsReviewWords': 15,
    },
  ];

  final List<String> createdDeckNames = [];
  final List<MapEntry<String, Json>> createdWords = [];

  @override
  Future<Json> uploadImage(String filePath) =>
      throw UnsupportedError('Unexpected upload');

  @override
  Future<Json> request(String method, String path, {Json? body}) async {
    final uri = Uri.parse(path);
    if (method == 'GET' && uri.path == '/vocabulary/decks') {
      return {'items': List<Json>.from(decks), 'nextCursor': null};
    }
    if (method == 'GET' && uri.path == '/vocabulary/summary') {
      return {
        'totals': {'totalWords': 37, 'rememberedWords': 14, 'needsReviewWords': 23},
        'decks': List<Json>.from(decks),
      };
    }
    if (method == 'POST' && uri.path == '/vocabulary/decks') {
      final payload = Map<String, dynamic>.from(body ?? const {});
      final name = (payload['name'] ?? '').toString();
      createdDeckNames.add(name);
      final newDeck = <String, dynamic>{
        'id': 'deck-created-${createdDeckNames.length}',
        'name': name,
        'version': 1,
        'totalWords': 0,
        'rememberedWords': 0,
        'needsReviewWords': 0,
      };
      decks.insert(0, newDeck);
      return {
        'id': newDeck['id'],
        'deck': newDeck,
        'receipt': {'commandId': payload['commandId']},
      };
    }
    final wordMatch = RegExp(r'^/vocabulary/decks/([^/]+)/words$').firstMatch(
      uri.path,
    );
    if (method == 'POST' && wordMatch != null) {
      final deckId = wordMatch.group(1)!;
      final payload = Map<String, dynamic>.from(body ?? const {});
      createdWords.add(MapEntry(deckId, payload));
      return {
        'word': {'id': 'word-1', ...payload},
        'receipt': {'commandId': payload['commandId']},
      };
    }
    return {};
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') return null;
          return null;
        });
  });

  test(
    'Static verification: owned V2 redesign files never reference persona-lingo.jpg',
    () {
      const files = [
        'lib/features/ai_tutor/ai_tutor_brand_avatar.dart',
        'lib/features/ai_tutor/ai_tutor_rich_text.dart',
        'lib/features/ai_tutor/ai_tutor_sheet.dart',
        'lib/features/ai_tutor/ai_tutor_sheet_widgets.dart',
        'lib/features/ai_tutor/ai_tutor_history_view.dart',
      ];
      for (final relPath in files) {
        final content = File(relPath).readAsStringSync();
        expect(
          content.contains('persona-lingo'),
          isFalse,
          reason: '$relPath must use official LingoRoad brand avatar',
        );
        expect(
          content.contains('personaAvatarAsset'),
          isFalse,
          reason: '$relPath must not use voice persona avatar',
        );
      }
    },
  );

  testWidgets(
    'AiTutorBrandAvatar renders official brand/logo with online dot and hero ring',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AiTutorBrandAvatar(size: 38, showOnlineDot: true),
                AiTutorBrandAvatar(size: 68, showHeroRing: true),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(AiTutorBrandAvatar), findsNWidgets(2));
      expect(find.byKey(const Key('aiTutorBrandOnlineDot')), findsOneWidget);
      final brandAssets = tester
          .widgetList<FigmaAsset>(find.byType(FigmaAsset))
          .where((a) => a.asset == 'brand/logo')
          .toList();
      expect(brandAssets.length, 2);
    },
  );

  testWidgets(
    'Welcome Bento 2x2 avoids duplicate chips when empty, reveals QuickActionChips after first turn, and Header + button resets chat',
    (tester) async {
      final repo = _RedesignTutorRepository()..remainingQuota = 4;
      final controller = AiTutorController(
        repository: repo,
        accountId: 'acc-bento',
        isCurrent: () => true,
      );
      await controller.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showAiTutorSheet(
                  context: context,
                  controller: controller,
                  vocabularyController: null,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Title unified to LingoRoad & quota warning color when <= 5
      expect(find.text('Trợ lý LingoRoad'), findsOneWidget);
      expect(find.text('Chào bạn! Mình là LingoRoad'), findsOneWidget);
      expect(
        find.text(
          'Hỏi từ vựng, cấu trúc ngữ pháp hoặc chọn nhanh gợi ý phù hợp trình độ B1 bên dưới để bắt đầu.',
        ),
        findsOneWidget,
      );
      final quotaText = tester.widget<Text>(
        find.text('Trình độ B1 · Còn 4/20 lượt hôm nay'),
      );
      expect(quotaText.style?.color, AppColors.warning300);

      // Empty state: Bento 2x2 visible, horizontal QuickActionChips hidden -> each suggestion appears ONCE
      expect(find.byKey(const Key('aiTutorWelcomeBentoGrid')), findsOneWidget);
      expect(find.byKey(const Key('aiTutorQuickActionChips')), findsNothing);
      expect(find.text('Ôn bài hôm qua'), findsOneWidget);
      expect(find.text('Hôm nay nên học gì?'), findsOneWidget);
      expect(find.text('Giải thích từ vựng'), findsOneWidget);
      expect(find.text('Tạo đề Viết / Nói'), findsOneWidget);

      // Tap Bento tile -> sends message -> QuickActionChips appears above chat
      await tester.tap(find.text('Ôn bài hôm qua'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('aiTutorWelcomeBentoGrid')), findsNothing);
      expect(find.byKey(const Key('aiTutorQuickActionChips')), findsOneWidget);
      expect(controller.messages.length, 2);

      // Header '+' (New Chat) button resets active thread immediately back to Welcome Bento
      final newChatHeaderBtn = find.byKey(const Key('aiTutorHeaderNewChat'));
      expect(newChatHeaderBtn, findsOneWidget);
      await tester.tap(newChatHeaderBtn);
      await tester.pumpAndSettle();

      expect(controller.messages, isEmpty);
      expect(find.byKey(const Key('aiTutorWelcomeBentoGrid')), findsOneWidget);
      expect(find.byKey(const Key('aiTutorQuickActionChips')), findsNothing);
    },
  );

  testWidgets(
    'screenContext banner sends contextual prompt and quota 0 turns error200 red',
    (tester) async {
      final repo = _RedesignTutorRepository()..remainingQuota = 0;
      final controller = AiTutorController(
        repository: repo,
        accountId: 'acc-ctx',
        isCurrent: () => true,
      );
      await controller.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showAiTutorSheet(
                  context: context,
                  controller: controller,
                  vocabularyController: null,
                  screenContext: (
                    screenLabel: 'Ngữ pháp · Hiện tại hoàn thành',
                    promptSuggestion:
                        'Giải thích nhanh chủ điểm Hiện tại hoàn thành kèm ví dụ dễ nhớ',
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      final zeroQuotaText = tester.widget<Text>(
        find.text('Trình độ B1 · Còn 0/20 lượt hôm nay'),
      );
      expect(zeroQuotaText.style?.color, AppColors.error200);

      final banner = find.byKey(const Key('aiTutorScreenContextBanner'));
      expect(banner, findsOneWidget);
      expect(
        find.text('Đang xem: Ngữ pháp · Hiện tại hoàn thành'),
        findsOneWidget,
      );
      expect(find.text('Chạm để hỏi nhanh chủ điểm này'), findsOneWidget);

      await tester.tap(banner);
      await tester.pumpAndSettle();

      expect(
        repo.sentMessages.single,
        'Giải thích nhanh chủ điểm Hiện tại hoàn thành kèm ví dụ dễ nhớ',
      );
    },
  );

  testWidgets(
    'wordFocus mode renders Context Sentence Quote Bar with highlighted target word',
    (tester) async {
      final repo = _RedesignTutorRepository();
      final rootCtrl = AiTutorController(
        repository: repo,
        accountId: 'acc-word',
        isCurrent: () => true,
      );
      final wordCtrl = rootCtrl.focusOnWord(
        word: 'resilient',
        sentence: 'Local communities remained resilient after the heavy storm.',
        cefr: 'B1',
        surfaceKind: 'reading',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showAiTutorSheet(
                  context: context,
                  controller: wordCtrl,
                  vocabularyController: null,
                  screenContext: (
                    screenLabel: 'Should stay hidden in wordFocus',
                    promptSuggestion: 'Hidden',
                  ),
                ),
                child: const Text('Open Word'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Word'));
      await tester.pumpAndSettle();

      expect(find.text('Giải thích “resilient”'), findsOneWidget);
      expect(find.byKey(const Key('aiTutorHeaderNewChat')), findsNothing);
      expect(find.byKey(const Key('aiTutorScreenContextBanner')), findsNothing);

      final quoteBar = find.byKey(const Key('aiTutorWordFocusQuoteBar'));
      expect(quoteBar, findsOneWidget);

      final richQuote = tester.widget<RichText>(
        find.descendant(of: quoteBar, matching: find.byType(RichText)),
      );
      expect(
        richQuote.text.toPlainText(),
        'Local communities remained resilient after the heavy storm.',
      );
      final rootSpan = richQuote.text as TextSpan;
      final leafSpans = <TextSpan>[];
      void collectSpans(InlineSpan span) {
        if (span is TextSpan) {
          if (span.text != null) leafSpans.add(span);
          span.children?.forEach(collectSpans);
        }
      }

      collectSpans(rootSpan);
      final highlightedSpan = leafSpans.firstWhere(
        (s) => s.text == 'resilient',
      );
      expect(highlightedSpan.style?.backgroundColor, AppColors.primary100);
      expect(highlightedSpan.style?.color, AppColors.primary900);
      expect(highlightedSpan.style?.fontWeight, FontWeight.w700);
    },
  );

  testWidgets(
    'AiTutorRichMessageBody formats bullets, formula box, copy button, refused card & preserves ContextualLookupText',
    (tester) async {
      final repo = _RedesignTutorRepository();
      final controller = AiTutorController(
        repository: repo,
        accountId: 'acc-rich',
        isCurrent: () => true,
      );
      await controller.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showAiTutorSheet(
                  context: context,
                  controller: controller,
                  vocabularyController: null,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Capsule input bar: counter hidden < 350, shown >= 350; send button turns charcoal #1A2029 when active
      IconButton sendBtn() =>
          tester.widget<IconButton>(find.byKey(const Key('aiTutorSendButton')));
      expect(
        sendBtn().style?.backgroundColor?.resolve({}),
        AppColors.grey100,
      );

      final longDraft = 'Explain present perfect clearly. ' * 12; // 396 chars
      await tester.enterText(find.byType(TextField), longDraft);
      await tester.pump();

      expect(
        sendBtn().style?.backgroundColor?.resolve({}),
        AppColors.grey900,
      );
      expect(find.byKey(const Key('aiTutorCharCounter')), findsOneWidget);
      expect(find.text('${longDraft.length}/500'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        'Giải thích thì hiện tại hoàn thành',
      );
      await tester.pump();
      expect(find.byKey(const Key('aiTutorCharCounter')), findsNothing);

      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      // Verify structured formula box + 2 bullet rows + ContextualLookupText on every block
      expect(find.byType(AiTutorFormulaBox), findsOneWidget);
      expect(find.byType(AiTutorBulletRow), findsNWidgets(2));
      expect(
        find.descendant(
          of: find.byType(AiTutorRichMessageBody),
          matching: find.byType(ContextualLookupText),
        ),
        findsNWidgets(4), // 1 intro paragraph + 1 formula + 2 bullets
      );

      // Verify User bubble styling (#E7F6ED + border primary500)
      final userMsgId = controller.messages.first.id;
      final userContainer = tester.widget<Container>(
        find.byKey(ValueKey('aiTutorUserBubble_$userMsgId')),
      );
      final userDeco = userContainer.decoration! as BoxDecoration;
      expect(userDeco.color, AppColors.primary25);
      expect(
        (userDeco.border! as Border).top.color,
        AppColors.primary500,
      );

      // Copy button transitions to 'Đã chép' and cleans up timer
      expect(find.text('Sao chép'), findsOneWidget);
      await tester.tap(find.text('Sao chép'));
      await tester.pump();
      expect(find.text('Đã chép'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Sao chép'), findsOneWidget);

      // Refused message renders warm warning card with shield icon
      repo
        ..nextStatus = 'refused'
        ..nextReplyVi =
            'Mình chỉ hỗ trợ các câu hỏi liên quan đến việc học tiếng Anh nhé.';
      await tester.enterText(find.byType(TextField), 'Dự đoán giá vàng');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
      expect(find.text('Ngoài phạm vi hỗ trợ học tập'), findsOneWidget);
    },
  );

  testWidgets(
    'Save vocabulary dialog ALWAYS offers creating a new deck even when existing decks are non-empty',
    (tester) async {
      final vocabRepo = _FakeDeckVocabularyRepository();
      final vocabCtrl = VocabularyController(
        repository: vocabRepo,
        accountId: 'acc-save-deck',
        isCurrent: () => true,
      );
      final tutorRepo = _RedesignTutorRepository()
        ..nextReplyVi = 'Giải thích từ meticulous:'
        ..nextVocabCard = const TutorVocabCard(
          word: 'meticulous',
          phonetic: '/məˈtɪkjələs/',
          partOfSpeech: 'adj',
          cefr: 'B2',
          meaningVi: 'tỉ mỉ, kỹ lưỡng',
          exampleEn: 'She is meticulous about grammar.',
          exampleVi: 'Cô ấy rất tỉ mỉ về ngữ pháp.',
        );
      final tutorCtrl = AiTutorController(
        repository: tutorRepo,
        accountId: 'acc-save-deck',
        isCurrent: () => true,
      );
      await tutorCtrl.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showAiTutorSheet(
                  context: context,
                  controller: tutorCtrl,
                  vocabularyController: vocabCtrl,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'meticulous');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      final saveBtn = find.textContaining('Lưu');
      await tester.ensureVisible(saveBtn.first);
      await tester.pumpAndSettle();
      await tester.tap(saveBtn.first);
      await tester.pumpAndSettle();

      // Existing decks are present AND "Tạo bộ mới: Từ vựng LingoRoad" is STILL visible!
      expect(find.text('Chọn bộ từ vựng để lưu'), findsOneWidget);
      expect(find.text('Từ vựng Bài đọc'), findsOneWidget);
      expect(find.text('IELTS Academic'), findsOneWidget);
      expect(find.text('Tạo bộ mới: Từ vựng LingoRoad'), findsOneWidget);

      await tester.tap(find.byKey(const Key('aiTutorCreateNewDeckButton')));
      await tester.pumpAndSettle();

      expect(vocabRepo.createdDeckNames, ['Từ vựng LingoRoad']);
      expect(vocabRepo.createdWords.length, 1);
      expect(vocabRepo.createdWords.single.key, 'deck-created-1');
      expect(vocabRepo.createdWords.single.value['english'], 'meticulous');
      expect(tutorCtrl.messages.last.savedDeckName, 'Từ vựng LingoRoad');

      vocabCtrl.dispose();
      tutorCtrl.dispose();
    },
  );

  testWidgets(
    'AiTutorTypingIndicator advances to 2nd step after 2.5s and disposes cleanly',
    (tester) async {
      final completer = Completer<TutorChatResult>();
      final repo = _RedesignTutorRepository()..pendingChat = completer;
      final controller = AiTutorController(
        repository: repo,
        accountId: 'acc-typing',
        isCurrent: () => true,
      );
      await controller.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showAiTutorSheet(
                  context: context,
                  controller: controller,
                  vocabularyController: null,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Xin chào');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(AiTutorTypingIndicator), findsOneWidget);
      expect(
        find.text('LingoRoad đang phân tích câu hỏi…'),
        findsOneWidget,
      );

      await tester.pump(const Duration(milliseconds: 2600));
      expect(
        find.text('Đang soạn lời giải theo trình độ của bạn…'),
        findsOneWidget,
      );

      completer.complete(
        const TutorChatResult(
          status: 'ok',
          replyVi: 'Chào bạn!',
          remainingDailyQuota: 17,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AiTutorTypingIndicator), findsNothing);
    },
  );

  testWidgets(
    'AiTutorHistoryView renders brand avatar, charcoal new-chat pill, and #F1FAF4 active session card',
    (tester) async {
      final repo = _RedesignTutorRepository();
      final controller = AiTutorController(
        repository: repo,
        accountId: 'acc-hist-v2',
        isCurrent: () => true,
      );
      await controller.initialize();
      await controller.sendMessage('Ôn tập câu điều kiện loại 2');

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showAiTutorSheet(
                  context: context,
                  controller: controller,
                  vocabularyController: null,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.history_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(AiTutorBrandAvatar), findsWidgets);
      expect(find.text('Lịch sử hội thoại'), findsOneWidget);
      expect(find.text('1/30 đoạn chat trên thiết bị'), findsOneWidget);
      expect(find.text('Đang mở'), findsOneWidget);
      expect(find.text('Đoạn chat mới'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);

      final activeMaterial = tester
          .widgetList<Material>(find.byType(Material))
          .where((m) => m.color == const Color(0xFFF1FAF4));
      expect(activeMaterial, isNotEmpty);
    },
  );
}
