import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/auth/session_controller.dart';
import 'package:mobile/features/placement/placement_pages.dart';
import 'package:mobile/main.dart';
import 'package:mobile/shared/figma_dropdown.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'test_helpers.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets(
    'Dropdown near the bottom opens above and back preserves selection',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String selected = 'UNKNOWN';
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: FigmaDropdown(
                  label: 'Trình độ',
                  value: selected,
                  items: const {
                    'UNKNOWN': 'Chưa biết',
                    'A1': 'A1',
                    'A2': 'A2',
                    'B1': 'B1',
                    'B2': 'B2',
                  },
                  onChanged: (value) => selected = value,
                ),
              ),
            ),
          ),
        ),
      );
      final trigger = find.descendant(
        of: find.byType(FigmaDropdown),
        matching: find.byType(InkWell),
      );
      final triggerTop = tester.getRect(trigger).top;
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('B2')).bottom, lessThan(triggerTop));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('B2'), findsNothing);
      expect(selected, 'UNKNOWN');
    },
  );
  testWidgets('Android back pops account pages without ending the session', (
    tester,
  ) async {
    final session = SessionController(FakeApi(signedIn: true));
    await tester.pumpWidget(MyApp(session: session));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hồ sơ của tôi'));
    await tester.pumpAndSettle();
    expect(find.text('Hồ sơ của tôi'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Cùng tìm điểm xuất phát của bạn'), findsOneWidget);
    expect(session.stage, SessionStage.ready);
  });
  testWidgets('Welcome opens registration and validates required fields', (
    tester,
  ) async {
    await tester.pumpWidget(MyApp(session: SessionController(FakeApi())));
    await tester.pumpAndSettle();
    expect(find.text('Tiếp tục với Email'), findsOneWidget);
    await tester.ensureVisible(find.text('Tiếp tục với Email'));
    await tester.tap(find.text('Tiếp tục với Email'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('authSwitch')));
    await tester.tap(find.byKey(const Key('authSwitch')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('authSubmit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('authSubmit')));
    await tester.pumpAndSettle();
    expect(find.text('Họ tên cần từ 2 đến 100 ký tự.'), findsOneWidget);
    expect(find.text('Nhập địa chỉ email hợp lệ.'), findsOneWidget);
  });
  testWidgets(
    'Incomplete profile routes to onboarding and saves selected goal',
    (tester) async {
      final api = FakeApi(signedIn: true, onboarding: true);
      await tester.pumpWidget(MyApp(session: SessionController(api)));
      await tester.pumpAndSettle();
      expect(find.text('Mục tiêu của bạn'), findsOneWidget);
      await tester.tap(find.byKey(const Key('learningPurpose')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thi chứng chỉ').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('20 phút'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20 phút'));
      await tester.pumpAndSettle();
      final chip = tester.widget<ChoiceChip>(
        find.ancestor(
          of: find.text('20 phút'),
          matching: find.byType(ChoiceChip),
        ),
      );
      expect(chip.selected, isTrue);
      expect(chip.labelStyle?.color, isNot(Colors.white));
      expect(chip.checkmarkColor, chip.labelStyle?.color);
      await tester.ensureVisible(find.text('Lưu và tiếp tục'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu và tiếp tục'));
      await tester.pumpAndSettle();
      expect(api.profile['dailyGoalMinutes'], 20);
      expect(api.profile['learningPurpose'], 'EXAM');
      expect(find.text('Cùng tìm điểm xuất phát của bạn'), findsOneWidget);
    },
  );
  testWidgets(
    'Question requires selection and keeps it after failed submission',
    (tester) async {
      final api = FakeApi()..failAnswer = true;
      await tester.pumpWidget(
        MaterialApp(home: QuestionPage(session: SessionController(api))),
      );
      await tester.pumpAndSettle();
      final next = find.descendant(
        of: find.byKey(const Key('submitAnswer')),
        matching: find.byType(ElevatedButton),
      );
      await tester.ensureVisible(next);
      expect(tester.widget<ElevatedButton>(next).onPressed, null);
      await tester.ensureVisible(find.byKey(const ValueKey('option-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('option-0')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(next);
      await tester.pumpAndSettle();
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text('Mất kết nối. Thử lại.'), findsOneWidget);
      expect(tester.widget<ElevatedButton>(next).onPressed, isNotNull);
      api.failAnswer = false;
      await tester.ensureVisible(next);
      await tester.pumpAndSettle();
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(api.submitted.single['selectedOption'], 'Hanoi');
      await tester.ensureVisible(find.text('Câu 2/5'));
      expect(find.text('Câu 2/5'), findsOneWidget);
    },
  );
  testWidgets('first placement completion opens result before Home', (
    tester,
  ) async {
    final api = FakeApi(signedIn: true)
      ..status = 'IN_PROGRESS'
      ..index = 9;
    final session = SessionController(api);
    await tester.pumpWidget(MyApp(session: session));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tiếp tục bài đang làm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu phần Nghe'));
    await tester.pumpAndSettle();
    final option = find.byKey(const ValueKey('option-0'));
    await tester.ensureVisible(option);
    await tester.tap(option);
    await tester.pumpAndSettle();
    final next = find.byKey(const Key('submitAnswer'));
    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(session.hasCompletedPlacement, isTrue);
    expect(find.byType(ResultPage), findsOneWidget);
    expect(find.text('Kết quả đầu vào'), findsOneWidget);
    expect(find.byKey(const Key('previewAvatar')), findsNothing);
    expect(find.text('Bắt đầu học'), findsOneWidget);
    await tester.tap(find.text('Bắt đầu học'));
    await tester.pumpAndSettle();
    expect(find.byType(ResultPage), findsNothing);
    expect(find.byKey(const Key('previewAvatar')), findsOneWidget);
  });

  testWidgets('ResultPage shows provisional result and unassessed skills', (
    tester,
  ) async {
    final session = SessionController(FakeApi(signedIn: true, completed: true));
    await tester.pumpWidget(
      MaterialApp(
        home: ResultPage(session: session, sessionId: 'sess-1'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.textContaining('CEFR B1'), 200);
    expect(find.textContaining('CEFR B1'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Viết'), 250);
    expect(find.text('Chưa đánh giá'), findsNWidgets(2));
    await tester.ensureVisible(find.text('Xem lại bài làm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem lại bài làm'));
    await tester.pumpAndSettle();
    expect(find.text('Xem lại bài làm'), findsOneWidget);
  });

  testWidgets(
    'Completed startup opens Home and tapping avatar opens ProfilePage with placement result',
    (tester) async {
      await tester.pumpWidget(
        MyApp(
          session: SessionController(FakeApi(signedIn: true, completed: true)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('previewAvatar')), findsOneWidget);
      await tester.tap(find.byKey(const Key('previewAvatar')));
      await tester.pumpAndSettle();
      expect(find.text('Hồ sơ của tôi'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('viewPlacementResultButton')),
      );
      await tester.tap(find.byKey(const Key('viewPlacementResultButton')));
      await tester.pumpAndSettle();
      final resultScroll = find
          .descendant(
            of: find.byType(ResultPage),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.textContaining('CEFR B1'),
        200,
        scrollable: resultScroll,
      );
      expect(find.textContaining('CEFR B1'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Viết'),
        250,
        scrollable: resultScroll,
      );
      expect(find.text('Chưa đánh giá'), findsNWidgets(2));
      await tester.ensureVisible(find.text('Xem lại bài làm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xem lại bài làm'));
      await tester.pumpAndSettle();
      expect(find.text('Xem lại bài làm'), findsOneWidget);
    },
  );
}
