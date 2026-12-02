import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/features/vocabulary/curated_topic_detail_widgets.dart';
import 'package:mobile/features/vocabulary/vocabulary_batch_add_page.dart';
import 'package:mobile/features/vocabulary/vocabulary_controller.dart';
import 'package:mobile/features/vocabulary/vocabulary_image_helper.dart';
import 'package:mobile/features/vocabulary/vocabulary_pages.dart';
import 'package:mobile/shared/app_button.dart';
import 'package:mobile/shared/learning_media_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'vocabulary_controller_test.dart' show FakeVocabularyRepository, summary;

const _imageUrl = '/media/vocabulary/test-image.png';
const _imagePicker = MethodChannel('plugins.flutter.io/image_picker');

Json _receipt(Json body) => {
  'receipt': {'commandId': body['commandId']},
};

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_imagePicker, (call) async {
      expect(call.method, 'pickImage');
      return 'gallery-photo.png';
    });
    for (final channel in const [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
    ]) {
      messenger.setMockMethodCallHandler(
        MethodChannel(channel),
        (_) async => null,
      );
    }
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async {
        if (call.method == 'create') {
          final playerId = (call.arguments as Map)['playerId'];
          messenger.setMockMethodCallHandler(
            MethodChannel('xyz.luan/audioplayers/events/$playerId'),
            (_) async => null,
          );
        }
        return null;
      },
    );
  });

  testWidgets('keeps an uploaded local media path in the batch word payload', (
    tester,
  ) async {
    final upload = Completer<Json>();
    final repository = FakeVocabularyRepository((method, path, body) async {
      if (path.endsWith('/words/batch')) {
        return {..._receipt(body!), 'words': body['words']};
      }
      return summary();
    }, imageHandler: (_) => upload.future);
    final controller = VocabularyController(
      repository: repository,
      accountId: 'word-image-test',
      isCurrent: () => true,
    );
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(const Size(430, 980));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => VocabularyBatchAddPage(
                    controller: controller,
                    deckId: 'deck',
                  ),
                ),
              ),
              child: const Text('Mở form'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Mở form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'tree');
    await tester.enterText(find.byType(TextField).at(1), 'cây');
    await tester.ensureVisible(find.text('Chọn ảnh'));
    await tester.tap(find.text('Chọn ảnh'));
    await tester.pumpAndSettle();
    expect(find.text('Đang tải ảnh lên…'), findsOneWidget);
    expect(
      tester.widget<CustomAppButton>(find.byType(CustomAppButton)).onPressed,
      isNull,
    );

    upload.complete({'url': _imageUrl});
    await tester.pumpAndSettle();
    final preview = tester.widget<VocabularyImageField>(
      find.byType(VocabularyImageField),
    );
    expect(preview.imageUrl, _imageUrl);
    expect(find.text('Ảnh đã chọn'), findsOneWidget);
    expect(
      tester.widget<LearningMediaImage>(find.byType(LearningMediaImage)).fit,
      BoxFit.contain,
    );
    await tester.tap(find.text('Lưu từ (1 từ)'));
    await tester.pumpAndSettle();

    final request = repository.calls.singleWhere(
      (call) => call['path'] == '/vocabulary/decks/deck/words/batch',
    );
    expect((request['body']['words'] as List).single['imageUrl'], _imageUrl);
  });

  testWidgets('saves and clears a personal deck cover from the menu', (
    tester,
  ) async {
    const path = '/vocabulary/decks/deck';
    const oldCover = '/media/vocabulary/old-cover.png';
    final deck = <String, dynamic>{
      'id': 'deck',
      'name': 'Bộ từ tự tạo',
      'version': 1,
      'canEditCover': true,
      'coverImageUrl': oldCover,
    };
    final repository = FakeVocabularyRepository((
      method,
      requestPath,
      body,
    ) async {
      if (requestPath == path) {
        if (method == 'PATCH') {
          expect(body!['expectedVersion'], deck['version']);
          deck['coverImageUrl'] = body['coverImageUrl'];
          deck['version'] = (deck['version'] as int) + 1;
          return {..._receipt(body), 'deck': Map.of(deck)};
        }
        return {'deck': Map.of(deck)};
      }
      if (requestPath.startsWith('$path/words')) return {'items': []};
      return summary();
    }, imageHandler: (_) async => {'url': _imageUrl});
    final controller = VocabularyController(
      repository: repository,
      accountId: 'deck-cover-test',
      isCurrent: () => true,
    );
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: VocabularyDeckPage(controller: controller, deckId: 'deck'),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> openCoverDialog() async {
      await tester.tap(find.byKey(const Key('vocabularyDeckMenu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đổi ảnh bìa'));
      await tester.pumpAndSettle();
    }

    await openCoverDialog();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_imagePicker, (_) async {
      throw PlatformException(
        code: 'no_valid_image_uri',
        message: 'Cannot find the selected image.',
      );
    });
    await tester.tap(find.text('Đổi ảnh'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Không mở được ảnh đã chọn'), findsOneWidget);
    expect(find.textContaining('PlatformException'), findsNothing);
    expect(
      tester.widget<SnackBar>(find.byType(SnackBar)).behavior,
      SnackBarBehavior.floating,
    );
    expect(
      tester
          .widget<VocabularyImageField>(find.byType(VocabularyImageField))
          .imageUrl,
      oldCover,
    );
    expect(
      repository.calls.where((call) => call['method'] == 'PATCH'),
      isEmpty,
    );
    messenger.setMockMethodCallHandler(
      _imagePicker,
      (_) async => 'new-cover.png',
    );
    await tester.tap(find.text('Đổi ảnh'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<VocabularyImageField>(find.byType(VocabularyImageField))
          .imageUrl,
      _imageUrl,
    );
    await tester.tap(find.text('Lưu ảnh bìa'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CuratedTopicHeroBackdrop>(
            find.byType(CuratedTopicHeroBackdrop),
          )
          .imageUrl,
      _imageUrl,
    );

    await openCoverDialog();
    await tester.tap(find.text('Gỡ ảnh'));
    await tester.pump();
    await tester.tap(find.text('Lưu ảnh bìa'));
    await tester.pumpAndSettle();
    final updates = repository.calls.where((call) => call['method'] == 'PATCH');
    expect(updates.map((call) => call['body']['coverImageUrl']), [
      _imageUrl,
      null,
    ]);
    expect(
      tester
          .widget<CuratedTopicHeroBackdrop>(
            find.byType(CuratedTopicHeroBackdrop),
          )
          .imageUrl,
      isNull,
    );
  });
}
