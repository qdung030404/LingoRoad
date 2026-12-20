import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/learning_sounds.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WidgetsBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
  });

  testWidgets('old per-app mute preference does not hide interaction audio', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'learning.feedbackSounds': false});
    final played = <LearningCue>[];
    await LearningSounds(
      player: (cue) async => played.add(cue),
    ).play(LearningCue.lesson);
    expect(played, [LearningCue.lesson]);
  });

  testWidgets('navigation and study cues follow lifecycle', (tester) async {
    final played = <LearningCue>[];
    final sounds = LearningSounds(player: (cue) async => played.add(cue));
    for (final cue in LearningCue.values) {
      await sounds.play(cue);
    }
    expect(played, LearningCue.values);
    played.clear();
    WidgetsBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.paused,
    );
    await sounds.play(LearningCue.navigate);
    WidgetsBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
    expect(played, isEmpty);
    await sounds.play(LearningCue.select);
    await sounds.play(LearningCue.select);
    expect(played, [LearningCue.select, LearningCue.select]);
  });

  test('every cue has a short bundled mono PCM sample', () async {
    for (final cue in LearningCue.values) {
      final bytes = await rootBundle.load(
        'assets/audio/feedback/${cue.name}.wav',
      );
      expect(bytes.getUint32(0), 0x52494646);
      expect(bytes.getUint32(8), 0x57415645);
      expect(bytes.getUint16(20, Endian.little), 1);
      expect(bytes.getUint16(22, Endian.little), 1);
      expect(bytes.getUint16(34, Endian.little), 16);
      final rate = bytes.getUint32(28, Endian.little);
      final seconds = bytes.getUint32(40, Endian.little) / rate;
      expect(seconds, inInclusiveRange(.05, .8), reason: cue.name);
    }
  });

  testWidgets(
    'overlapping cues are skipped and audio errors do not block study',
    (tester) async {
      final finished = Completer<void>();
      var count = 0;
      final sounds = LearningSounds(
        player: (_) async {
          count++;
          await finished.future;
          throw StateError('No device audio');
        },
      );
      final first = sounds.play(LearningCue.lesson);
      await sounds.play(LearningCue.lesson);
      finished.complete();
      await first;
      await sounds.play(LearningCue.promotion);
      expect(count, 2);
    },
  );
}
