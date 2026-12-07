import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/vocabulary/vocabulary_tts_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('flutter_tts');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('returns false for empty or whitespace text without calling TTS', () async {
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          return 1;
        });

    final helper = VocabularyTtsHelper();
    expect(await helper.speak('   '), isFalse);
    expect(calls, isEmpty);
    helper.dispose();
  });

  test('configures en-US once and speaks trimmed text', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return 1;
        });

    final helper = VocabularyTtsHelper();
    expect(await helper.speak('  resilient  '), isTrue);
    expect(await helper.speak('adapt'), isTrue);

    final methods = calls.map((c) => c.method).toList();
    expect(
      methods.where((m) => m == 'setLanguage').length,
      1,
    );
    expect(
      methods.where((m) => m == 'setSpeechRate').length,
      1,
    );
    expect(
      methods.where((m) => m == 'awaitSpeakCompletion').length,
      1,
    );
    expect(methods.where((m) => m == 'speak').length, 2);
    expect(
      calls.where((c) => c.method == 'speak').map((c) => c.arguments),
      ['resilient', 'adapt'],
    );
    helper.dispose();
  });

  test('retries configuration on next speak if initial setup throws', () async {
    var shouldFailSetup = true;
    var languageCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'setLanguage') {
            languageCalls++;
            if (shouldFailSetup) {
              throw PlatformException(code: 'tts_init_error');
            }
          }
          return 1;
        });

    final helper = VocabularyTtsHelper();
    expect(await helper.speak('hello'), isFalse);

    shouldFailSetup = false;
    expect(await helper.speak('hello'), isTrue);
    expect(languageCalls, 2);
    helper.dispose();
  });

  test('returns false and prevents speaking after dispose (including mid-await)', () async {
    final speakCompleter = Completer<int>();
    var speakCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'speak') {
            speakCalls++;
            return speakCompleter.future;
          }
          return 1;
        });

    final helper = VocabularyTtsHelper();
    final pendingSpeak = helper.speak('abandon');
    await Future<void>.delayed(Duration.zero);
    helper.dispose();
    speakCompleter.complete(1);

    expect(await pendingSpeak, isFalse);
    expect(await helper.speak('after'), isFalse);
    expect(speakCalls, 1);
  });

  test('fails fast without speaking when setLanguage reports unavailable', () async {
    final methods = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          methods.add(call.method);
          if (call.method == 'setLanguage') return 0;
          return 1;
        });

    final helper = VocabularyTtsHelper();
    expect(await helper.speak('airport'), isFalse);
    expect(methods, ['setLanguage']);
    helper.dispose();
  });

  test('returns false and issues stop when speak times out', () async {
    final pending = Completer<int>();
    final methods = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          methods.add(call.method);
          if (call.method == 'speak') return pending.future;
          return 1;
        });

    final helper = VocabularyTtsHelper(
      null,
      const Duration(milliseconds: 50),
      const Duration(milliseconds: 50),
    );
    expect(await helper.speak('passport'), isFalse);
    expect(methods.where((m) => m == 'stop').length, 2);
    pending.complete(1);
    helper.dispose();
  });
}
