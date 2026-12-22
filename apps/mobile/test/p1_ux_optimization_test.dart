import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/auth/firebase_identity.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_controller.dart';
import 'package:mobile/features/auth/session_controller.dart';
import 'package:mobile/features/demo_shell.dart';
import 'package:mobile/features/grammar/grammar_catalogue_view.dart';
import 'package:mobile/features/grammar/grammar_controller.dart';
import 'package:mobile/features/grammar/grammar_repository.dart';
import 'package:mobile/features/learning/home_cache.dart';
import 'package:mobile/features/learning/learning_preview.dart';
import 'package:mobile/features/vocabulary/vocabulary_controller.dart';
import 'package:mobile/shared/network_media_disk_cache.dart';
import 'grammar_catalogue_test.dart' show FakeGrammarRepository;
import 'test_helpers.dart';

String _jwtWithExp(DateTime expiresAt) {
  final header = base64Url.encode(utf8.encode('{"alg":"RS256"}'));
  final payload = base64Url.encode(
    utf8.encode('{"exp":${expiresAt.toUtc().millisecondsSinceEpoch ~/ 1000}}'),
  );
  return '$header.$payload.sig';
}

Json _validHomeSnapshot() => {
  'date': homeLearningDate(),
  'totals': {
    'completedLessonCount': 2,
    'activeSeconds': 600,
    'dailyGoalMinutes': 10,
  },
  'today': {'date': homeLearningDate(), 'activeSeconds': 600, 'goalMet': true},
  'days': const <Json>[],
  'preferences': const {
    'dailyGoalMinutes': 10,
    'preferredKinds': ['GRAMMAR', 'VOCABULARY'],
  },
  'planStatus': 'ready',
  'plan': const {'items': <Json>[]},
  'unreadNotificationCount': 0,
};

class _TrackingPreviewApi extends FakeApi {
  _TrackingPreviewApi() : super(signedIn: true, completed: true);
  bool? todayLessonCompleted;

  @override
  Future<Json> request(
    String method,
    String path, {
    Json? data,
    bool auth = true,
    Duration? receiveTimeout,
  }) async {
    requestedPaths.add(path);
    if (path == '/learning/home') {
      final snapshot = _validHomeSnapshot();
      final completed = todayLessonCompleted;
      if (completed != null) {
        snapshot['plan'] = {
          'date': homeLearningDate(),
          'version': 1,
          'completedCount': completed ? 1 : 0,
          'totalCount': 1,
          'estimatedMinutes': 10,
          'items': [
            {
              'id': 'p1',
              'lessonId': 'daily-grammar',
              'title': 'Daily grammar',
              'kind': 'GRAMMAR',
              'estimatedMinutes': 10,
              'completed': completed,
              if (completed) 'completedAttemptId': 'attempt-1',
            },
          ],
        };
      }
      return snapshot;
    }
    if (path == '/learning/lessons') return {'items': const <Json>[]};
    if (path == '/learning/summary') return {'lessons': const <Json>[]};
    if (path == '/learning/history') return {'items': const <Json>[]};
    if (path == '/learning/daily/today' || path.startsWith('/learning/daily')) {
      return {
        'today': {
          'date': homeLearningDate(),
          'activeSeconds': 600,
          'goalMet': true,
        },
        'days': const <Json>[],
        'totals': {'completedLessonCount': 2, 'activeSeconds': 600},
      };
    }
    if (path == '/vocabulary/summary') {
      return {
        'totals': {'totalWords': 0, 'rememberedWords': 0},
        'decks': const <Json>[],
      };
    }
    if (path == '/vocabulary/topics') return {'topics': const <Json>[]};
    if (path == '/vocabulary/decks') return {'decks': const <Json>[]};
    if (path.startsWith('/grammar')) {
      if (path.contains('levels')) return {'levels': const <Json>[]};
      return {'tree': const <Json>[]};
    }
    if (path.startsWith('/notifications')) {
      return {'items': const <Json>[], 'unreadCount': 0};
    }
    return super.request(
      method,
      path,
      data: data,
      auth: auth,
      receiveTimeout: receiveTimeout,
    );
  }
}

class _LargeGrammarRepository extends FakeGrammarRepository {
  @override
  Future<List<GrammarTreeNode>> fetchTree() async => <GrammarTreeNode>[
    GrammarTreeNode(
      id: 'root-id',
      code: 'grammar',
      parentCode: null,
      cefrLevel: 'A1',
      isLeaf: false,
      titleEn: 'English Grammar',
      titleVi: 'Hệ thống Ngữ pháp',
      summaryVi: '',
      orderIndex: 0,
      prerequisiteCodes: const <String>[],
      lessonCount: 40,
      learnerStatus: null,
      children: <GrammarTreeNode>[
        GrammarTreeNode(
          id: 'group-large',
          code: 'grammar.tenses',
          parentCode: 'grammar',
          cefrLevel: 'A1',
          isLeaf: false,
          titleEn: 'Verb Tenses',
          titleVi: 'Hệ thống Thì',
          summaryVi: 'Danh sách bài ngữ pháp dài',
          orderIndex: 1,
          prerequisiteCodes: const <String>[],
          lessonCount: 40,
          learnerStatus: null,
          children: List<GrammarTreeNode>.generate(
            40,
            (i) => GrammarTreeNode(
              id: 'leaf-$i',
              code: 'grammar.tenses.item_$i',
              parentCode: 'grammar.tenses',
              cefrLevel: 'A1',
              isLeaf: true,
              titleEn: 'Grammar Rule $i',
              titleVi: 'Chuyên đề Ngữ pháp $i',
              summaryVi: 'Mô tả chuyên đề $i',
              orderIndex: i,
              prerequisiteCodes: const <String>[],
              lessonCount: 1,
              learnerStatus: 'NOT_STARTED',
              children: const <GrammarTreeNode>[],
            ),
          ),
        ),
      ],
    ),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('lingoroad/reminders'),
      (_) async => null,
    );
  });

  group('FirebaseIdentity JWT cache & single-flight coalescing', () {
    test(
      'caches valid JWT in RAM, coalesces concurrent reads, and expires within safety margin',
      () async {
        var now = DateTime.utc(2026, 11, 28, 12, 0, 0);
        var uid = 'uid-1';
        var fetchCount = 0;
        Completer<String?>? gate;

        final identity = FirebaseIdentity(
          now: () => now,
          uidReader: () => uid,
          tokenFetcher: (forceRefresh) async {
            fetchCount++;
            final pending = gate;
            if (pending != null) return pending.future;
            final seq = fetchCount;
            return '${_jwtWithExp(now.add(const Duration(minutes: 10)))}-$seq';
          },
        );

        gate = Completer<String?>();
        final first = identity.idToken();
        final second = identity.idToken();
        expect(fetchCount, 1);
        final token1 = _jwtWithExp(now.add(const Duration(minutes: 10)));
        gate.complete(token1);
        gate = null;
        expect(await Future.wait([first, second]), [token1, token1]);
        expect(fetchCount, 1);

        // Cache hit inside validity window (> 60s before exp).
        now = now.add(const Duration(minutes: 8, seconds: 59));
        expect(await identity.idToken(), token1);
        expect(fetchCount, 1);

        // Entering 60s safety margin refreshes token.
        now = now.add(const Duration(seconds: 2));
        final refreshed = await identity.idToken();
        expect(refreshed, isNot(token1));
        expect(fetchCount, 2);

        // UID change resets cached token immediately.
        uid = 'uid-2';
        await identity.idToken();
        expect(fetchCount, 3);
      },
    );

    test(
      'forceRefresh bypasses cache and coalesces concurrent non-force reads',
      () async {
        final now = DateTime.utc(2026, 11, 28, 12, 0, 0);
        var fetchCount = 0;
        final gates = <Completer<String?>>[];
        final forceFlags = <bool>[];

        final identity = FirebaseIdentity(
          now: () => now,
          uidReader: () => 'uid-1',
          tokenFetcher: (forceRefresh) {
            fetchCount++;
            forceFlags.add(forceRefresh);
            final completer = Completer<String?>();
            gates.add(completer);
            return completer.future;
          },
        );

        final initial = identity.idToken();
        final t1 = _jwtWithExp(now.add(const Duration(minutes: 30)));
        gates.removeAt(0).complete(t1);
        expect(await initial, t1);

        final forced = identity.idToken(forceRefresh: true);
        final joined = identity.idToken();
        expect(fetchCount, 2);
        expect(forceFlags, [false, true]);
        final t2 = _jwtWithExp(now.add(const Duration(minutes: 60)));
        gates.removeAt(0).complete(t2);
        expect(await Future.wait([forced, joined]), [t2, t2]);
      },
    );

    test(
      'maps deleted Firebase user error during token refresh to 401 unauthorized and clears cache',
      () async {
        final now = DateTime.utc(2026, 11, 28, 12, 0, 0);
        var callCount = 0;
        final identity = FirebaseIdentity(
          now: () => now,
          uidReader: () => 'uid-deleted',
          tokenFetcher: (forceRefresh) async {
            callCount++;
            if (!forceRefresh && callCount == 1) {
              return _jwtWithExp(now.add(const Duration(minutes: 30)));
            }
            throw FirebaseAuthException(code: 'user-not-found');
          },
        );

        expect(await identity.idToken(), isNotEmpty);
        await expectLater(
          identity.idToken(forceRefresh: true),
          throwsA(
            isA<ApiFailure>()
                .having((e) => e.unauthorized, 'unauthorized', isTrue)
                .having((e) => e.code, 'code', 'user-not-found'),
          ),
        );
      },
    );
  });

  group('DemoShell SWR startup & LearningPreview direct tab jump', () {
    testWidgets('pull down on Home fetches fresh home and vocabulary data', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = _TrackingPreviewApi()..todayLessonCompleted = false;
      final session = SessionController(api);
      await session.initialize();
      await tester.pumpWidget(MaterialApp(home: DemoShell(session: session)));
      await tester.pumpAndSettle();
      int calls(String endpoint) =>
          api.requestedPaths.where((path) => path == endpoint).length;
      final beforeHome = calls('/learning/home');
      final beforeVocab = calls('/vocabulary/summary');
      final list = find.byKey(const PageStorageKey('preview-content-0'));
      expect(list, findsOneWidget);
      expect(find.text('Bắt đầu bài này'), findsOneWidget);
      api.todayLessonCompleted = true;
      await tester.fling(list, const Offset(0, 360), 1000);
      await tester.pumpAndSettle();
      expect(calls('/learning/home'), beforeHome + 1);
      expect(calls('/vocabulary/summary'), beforeVocab + 1);
      expect(find.text('Ngữ pháp · Đã hoàn thành'), findsOneWidget);
      expect(find.text('Bắt đầu bài này'), findsNothing);
      expect(find.byKey(const Key('previewAvatar')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      session.dispose();
    });

    testWidgets(
      'DemoShell renders cached LearningPreview immediately with startupSwrProgress while loading',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final api = _TrackingPreviewApi();
        final session = SessionController(api);
        addTearDown(session.dispose);
        session.stage = SessionStage.loading;
        session.cachedHome = _validHomeSnapshot();
        session.cachedAccount = {
          'id': 'user-swr',
          'name': 'Minh SWR',
          'placementCefr': 'B1',
        };

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: DemoShell(session: session),
          ),
        );
        await tester.pump();

        expect(find.byKey(const Key('startupSwrProgress')), findsOneWidget);
        expect(find.byType(LearningPreview), findsOneWidget);
        expect(find.textContaining('Minh SWR'), findsOneWidget);
      },
    );

    testWidgets(
      'DemoShell transition from SWR loading to ready preserves LearningPreview state without duplicate /learning/home',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final api = _TrackingPreviewApi();
        final session = SessionController(api);
        addTearDown(session.dispose);
        session.stage = SessionStage.loading;
        session.cachedHome = _validHomeSnapshot();
        session.cachedAccount = {
          'id': 'user-swr',
          'name': 'Minh SWR',
          'placementCefr': 'B1',
        };

        late StateSetter rebuildShell;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: StatefulBuilder(
              builder: (context, setState) {
                rebuildShell = setState;
                return DemoShell(session: session);
              },
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byKey(const Key('startupSwrProgress')), findsOneWidget);
        final previewStateBefore = tester.state(find.byType(LearningPreview));
        final homeCallsBefore = api.requestedPaths
            .where((p) => p == '/learning/home')
            .length;
        expect(homeCallsBefore, 1);
        expect(
          api.requestedPaths.any(
            (p) =>
                p.startsWith('/ai-tutor/sessions') ||
                p.startsWith('/ai-tutor/bookmarks'),
          ),
          isFalse,
        );

        rebuildShell(() {
          session.user = {
            'id': 'user-swr',
            'name': 'Minh Live',
            'profile': {'dailyGoalMinutes': 10},
          };
          session.placement = {'hasCompleted': true, 'estimatedCefr': 'B1'};
          session.stage = SessionStage.ready;
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byKey(const Key('startupSwrProgress')), findsNothing);
        expect(
          identical(tester.state(find.byType(LearningPreview)), previewStateBefore),
          isTrue,
        );
        final homeCallsAfter = api.requestedPaths
            .where((p) => p == '/learning/home')
            .length;
        expect(homeCallsAfter, homeCallsBefore);
      },
    );

    test(
      'AiTutorController.computeIsoWeekKey matches UTC+7 Vietnam ISO week format',
      () {
        // 2026-12-08T10:00:00Z -> 2026-12-08 17:00 ICT (Tuesday of ISO week 50)
        expect(
          AiTutorController.computeIsoWeekKey(DateTime.utc(2026, 12, 8, 10, 0)),
          '2026-W50',
        );
        // 2026-12-06T18:00:00Z -> 2026-12-07 01:00 ICT (Monday of ISO week 50)
        expect(
          AiTutorController.computeIsoWeekKey(DateTime.utc(2026, 12, 6, 18, 0)),
          '2026-W50',
        );
        // 2026-12-06T16:59:00Z -> 2026-12-06 23:59 ICT (Sunday of ISO week 49)
        expect(
          AiTutorController.computeIsoWeekKey(DateTime.utc(2026, 12, 6, 16, 59)),
          '2026-W49',
        );
      },
    );

    testWidgets(
      'jumping from tab 0 to tab 4 skips intermediate _loadTab requests for tabs 1..3',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final api = _TrackingPreviewApi();
        final session = SessionController(api);
        addTearDown(session.dispose);
        session.user = {
          'id': 'user-1',
          'name': 'Anna',
          'profile': {'dailyGoalMinutes': 10},
        };
        session.placement = {'hasCompleted': true, 'estimatedCefr': 'B1'};
        session.stage = SessionStage.ready;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: LearningPreview(account: session),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        api.requestedPaths.clear();
        await tester.tap(find.byKey(const Key('previewTab4')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          api.requestedPaths.any(
            (p) =>
                p == '/learning/lessons' ||
                p == '/vocabulary/summary' ||
                p == '/vocabulary/topics',
          ),
          isFalse,
        );
      },
    );
  });

  group('GrammarController debounce/memoization & WordPlaybackTracker', () {
    test('GrammarController debounces search and memoizes visibleGroups', () async {
      final controller = GrammarController(repository: FakeGrammarRepository());
      addTearDown(controller.dispose);
      await controller.load();

      final initialVisible = controller.visibleGroups;
      expect(identical(controller.visibleGroups, initialVisible), isTrue);

      var notifyCount = 0;
      controller.addListener(() => notifyCount++);

      controller.setSearchQuery(
        'present',
        debounce: true,
        delay: const Duration(milliseconds: 40),
      );
      controller.setSearchQuery(
        'simple',
        debounce: true,
        delay: const Duration(milliseconds: 40),
      );
      expect(controller.searchQuery, isEmpty);
      expect(notifyCount, 0);

      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(controller.searchQuery, 'simple');
      expect(notifyCount, 1);
      final filtered = controller.visibleGroups;
      expect(identical(controller.visibleGroups, filtered), isTrue);
      expect(identical(filtered, initialVisible), isFalse);
    });

    testWidgets(
      'GrammarCatalogueView virtualizes large topic lists in SliverList',
      (tester) async {
        tester.view.physicalSize = const Size(430, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final controller = GrammarController(
          repository: _LargeGrammarRepository(),
        );
        addTearDown(controller.dispose);
        await controller.load();
        if (!controller.isGroupExpanded('grammar.tenses')) {
          controller.toggleGroup('grammar.tenses');
        }

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: CustomScrollView(
                slivers: [
                  GrammarCatalogueView(controller: controller, asSliver: true),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SliverList), findsOneWidget);
        expect(find.text('Chuyên đề Ngữ pháp 0'), findsOneWidget);
        expect(find.text('Chuyên đề Ngữ pháp 39'), findsNothing);
      },
    );

    test(
      'WordPlaybackTracker notifies only affected word listenables',
      () {
        final tracker = WordPlaybackTracker();
        addTearDown(tracker.dispose);

        var aCalls = 0;
        var bCalls = 0;
        var cCalls = 0;
        tracker.listen('w-a').addListener(() => aCalls++);
        tracker.listen('w-b').addListener(() => bCalls++);
        tracker.listen('w-c').addListener(() => cCalls++);

        tracker.setPlaying('w-a');
        expect([aCalls, bCalls, cCalls], [1, 0, 0]);
        expect(tracker.listen('w-a').value, isTrue);

        tracker.setPlaying('w-b');
        expect([aCalls, bCalls, cCalls], [2, 1, 0]);
        expect(tracker.listen('w-a').value, isFalse);
        expect(tracker.listen('w-b').value, isTrue);

        tracker.setPlaying('w-b');
        expect([aCalls, bCalls, cCalls], [2, 1, 0]);

        tracker.setPlaying(null);
        expect([aCalls, bCalls, cCalls], [2, 2, 0]);
      },
    );
  });

  group('Phase 5: HomeCache 128 KB ceiling & NetworkMediaDiskCache', () {
    test('HomeCache persists snapshots larger than 32 KB up to 128 KB', () async {
      SharedPreferences.setMockInitialValues({});
      final cache = HomeCache(
        server: 'https://api.example.com',
        project: 'demo',
        uid: 'u-large',
      );
      final snapshot = _validHomeSnapshot();
      snapshot['plan'] = {
        'items': List.generate(
          90,
          (i) => {
            'id': 'item-$i',
            'title': 'Bài học rất chi tiết số $i ' * 16,
            'completed': false,
          },
        ),
      };
      final rawLen = jsonEncode(snapshot).length;
      expect(rawLen, greaterThan(32 * 1024));
      expect(rawLen, lessThan(128 * 1024));

      await cache.write(snapshot);
      final restored = await cache.read();
      expect(restored, isNotNull);
      expect((restored!['plan'] as Map)['items'], hasLength(90));
    });

    test(
      'NetworkMediaDiskCache coalesces concurrent fetches, persists to disk, and hits peekSync',
      () async {
        final tmpDir = await Directory.systemTemp.createTemp('lr_img_cache_');
        var fetchCalls = 0;
        final fakeDio = Dio();
        fakeDio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) async {
              fetchCalls++;
              await Future<void>.delayed(const Duration(milliseconds: 20));
              handler.resolve(
                Response<List<int>>(
                  requestOptions: options,
                  statusCode: 200,
                  data: <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
                ),
              );
            },
          ),
        );

        NetworkMediaDiskCache.resetForTest();
        NetworkMediaDiskCache.debugOverrideDir = tmpDir;
        NetworkMediaDiskCache.debugOverrideDio = fakeDio;
        addTearDown(() async {
          NetworkMediaDiskCache.resetForTest();
          if (await tmpDir.exists()) {
            await tmpDir.delete(recursive: true);
          }
        });

        const url = 'https://cdn.example.com/media/sample-cover.png';
        expect(NetworkMediaDiskCache.peekSync(url), isNull);

        final results = await Future.wait([
          NetworkMediaDiskCache.getOrFetch(url),
          NetworkMediaDiskCache.getOrFetch(url),
        ]);
        expect(fetchCalls, 1);
        expect(results[0], isNotNull);
        expect(results[1]?.path, results[0]?.path);
        expect(await results[0]!.exists(), isTrue);
        expect(NetworkMediaDiskCache.peekSync(url)?.path, results[0]?.path);
      },
    );
  });
}
