import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/learning/home_dashboard.dart';
import 'package:mobile/features/learning/preview_model.dart';
import 'package:mobile/features/learning/word_library.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('homeGreeting', () {
    test('returns morning greeting between 05:00 and 11:59', () {
      expect(homeGreeting(DateTime(2026, 12, 5, 5)), 'Chào buổi sáng');
      expect(homeGreeting(DateTime(2026, 12, 5, 8)), 'Chào buổi sáng');
      expect(homeGreeting(DateTime(2026, 12, 5, 11, 59)), 'Chào buổi sáng');
    });

    test('returns afternoon greeting between 12:00 and 17:59', () {
      expect(homeGreeting(DateTime(2026, 12, 5, 12)), 'Chào buổi chiều');
      expect(homeGreeting(DateTime(2026, 12, 5, 14)), 'Chào buổi chiều');
      expect(homeGreeting(DateTime(2026, 12, 5, 17, 59)), 'Chào buổi chiều');
    });

    test('returns evening greeting from 18:00 to 04:59', () {
      expect(homeGreeting(DateTime(2026, 12, 5, 18)), 'Chào buổi tối');
      expect(homeGreeting(DateTime(2026, 12, 5, 20)), 'Chào buổi tối');
      expect(homeGreeting(DateTime(2026, 12, 5, 2)), 'Chào buổi tối');
    });

    testWidgets(
      'HomeDashboard places greeting to the right of avatar with larger name on second line',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final model = PreviewModel();
        final library = WordLibrary();
        addTearDown(model.dispose);
        addTearDown(library.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: HomeDashboard(
                model: model,
                library: library,
                displayName: 'Hùng',
                onProfile: () {},
                onLesson: () {},
                onGrammar: () {},
                onWords: () {},
                onReview: () {},
                onDeck: (_) {},
              ),
            ),
          ),
        );

        final avatarRect = tester.getRect(
          find.byKey(const Key('previewAvatar')),
        );
        final greetingRect = tester.getRect(
          find.byKey(const Key('homeGreeting')),
        );
        final nameFinder = find.byKey(const Key('homeGreetingName'));
        final nameRect = tester.getRect(nameFinder);
        final nameText = tester.widget<Text>(nameFinder);

        expect(greetingRect.left, greaterThanOrEqualTo(avatarRect.right));
        expect(avatarRect.width, greaterThanOrEqualTo(68));
        expect(nameRect.top, greaterThan(greetingRect.top));
        expect(nameText.data, 'Hùng');
        expect(nameText.style?.fontSize, greaterThanOrEqualTo(34));
        expect(find.byKey(const Key('homeGreetingWaveIcon')), findsOneWidget);
      },
    );
  });
}
