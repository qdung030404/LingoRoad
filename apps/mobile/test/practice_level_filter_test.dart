import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/learning/learning_widgets.dart';
import 'package:mobile/features/learning/practice_item_card.dart';
import 'package:mobile/shared/learning_media_image.dart';
import 'package:mobile/shared/practice_level_filter.dart';

void main() {
  testWidgets(
    'PracticeLevelDropdown shows Tất cả, displays counts in menu, selects level, and updates trigger label',
    (tester) async {
      String? selected;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: PracticeLevelDropdown(
                    triggerKey: const ValueKey('test-level-dropdown'),
                    levels: const ['A1', 'A2'],
                    selected: selected,
                    counts: const {'A1': 3, 'A2': 1},
                    totalCount: 4,
                    onSelected: (value) => setState(() => selected = value),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Tất cả'), findsOneWidget);
      expect(find.text('Cấp độ A1'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('test-level-dropdown')));
      await tester.pumpAndSettle();

      expect(find.text('Cấp độ A1'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Cấp độ A2'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('practice-level-option-A1')),
      );
      await tester.pumpAndSettle();

      expect(selected, 'A1');
      // Menu closed (option row keys gone) and trigger now shows 'Cấp độ A1'
      expect(
        find.byKey(const ValueKey<String>('practice-level-option-ALL')),
        findsNothing,
      );
      expect(find.text('Cấp độ A1'), findsOneWidget);
    },
  );

  testWidgets(
    'PracticeItemCard omits Chưa học when notStarted and renders LearningMediaImage for writing asset',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: PracticeItemCard(
                inkKey: const ValueKey('test-practice-card'),
                title: 'Giới thiệu bản thân với câu lạc bộ',
                description: 'You just joined an English club.',
                imageUrl: 'assets/illustrations/scene-campus-cafe.jpg',
                fallbackIcon: Icons.edit_note_rounded,
                status: PracticeItemStatus.notStarted,
                onTap: () {},
                pills: const [
                  LearningPill('25–40 từ', small: true),
                  LearningPill('A1', small: true),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Chưa học'), findsNothing);
      expect(find.byType(LearningMediaImage), findsOneWidget);
      expect(find.text('Giới thiệu bản thân với câu lạc bộ'), findsOneWidget);
    },
  );
}
