import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/auth/session_controller.dart';
import 'package:mobile/features/learning/home_cache.dart';
import 'package:mobile/features/learning/learning_preview.dart';
import 'package:mobile/features/notifications/notification_controller.dart';
import 'package:mobile/features/notifications/notification_models.dart';
import 'package:mobile/features/notifications/notification_repository.dart';
import 'package:mobile/features/notifications/notifications_page.dart';
import 'package:mobile/features/profile/app_update.dart';
import 'package:mobile/features/profile/app_update_coordinator.dart';
import 'package:mobile/features/profile/app_update_dialog.dart';
import 'package:mobile/features/profile/reminder_coordinator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_helpers.dart';

const _repo = 'qdung030404/LingoRoad';
final _sha = List.filled(64, 'b').join();

Map<String, dynamic> _githubReleaseJson({
  String version = '1.10.0',
  int size = 12 * 1024 * 1024,
  String? body = '## Điểm mới\n- Cải thiện tốc độ tải lộ trình học\n- Sửa lỗi nhỏ',
}) {
  final filename = 'LingoRoad-v$version-arm64-v8a-release.apk';
  return {
    'tag_name': 'v$version',
    'draft': false,
    'prerelease': false,
    'body': ?body,
    'assets': [
      {
        'name': filename,
        'state': 'uploaded',
        'size': size,
        'digest': 'sha256:$_sha',
        'browser_download_url':
            'https://github.com/$_repo/releases/download/v$version/$filename',
      },
    ],
  };
}

class _FakeGithubAdapter implements HttpClientAdapter {
  _FakeGithubAdapter({this.releaseVersion = '1.10.0'});

  String releaseVersion;
  static const apkBytes = <int>[10, 20, 30, 40];
  static const body = '## Điểm mới\n- Cải thiện tốc độ tải lộ trình học';
  int releaseCheckCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.uri.host == 'api.github.com') {
      releaseCheckCount++;
      return ResponseBody.fromString(
        jsonEncode(
          _githubReleaseJson(
            version: releaseVersion,
            size: apkBytes.length,
            body: body,
          ),
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.uri.host == 'github.com') {
      return ResponseBody.fromString(
        '',
        302,
        headers: {
          'location': [
            'https://release-assets.githubusercontent.com/update.apk',
          ],
        },
      );
    }
    return ResponseBody.fromBytes(apkBytes, 200);
  }

  @override
  void close({bool force = false}) {}
}

class _WidgetTestUpdateService extends AppUpdateService {
  _WidgetTestUpdateService({required super.dio, required this.apkFile});

  final File apkFile;

  @override
  Future<File> download(
    AppUpdateRelease release,
    void Function(int) progress,
  ) async {
    progress(50);
    progress(100);
    return apkFile;
  }

  @override
  Future<void> discard(File apk) async {}
}

class _EmptyNotificationsFakeApi extends FakeApi {
  _EmptyNotificationsFakeApi({this.serverUnreadCount = 0})
    : super(signedIn: true, completed: true);

  int serverUnreadCount;

  @override
  Future<Json> request(
    String method,
    String path, {
    Json? data,
    bool auth = true,
    Duration? receiveTimeout,
  }) async {
    final today = homeLearningDate();
    if (method == 'GET' && path == '/learning/home') {
      return {
        'date': today,
        'planStatus': 'ready',
        'unreadNotificationCount': serverUnreadCount,
        'preferences': {
          'learningPurpose': 'WORK',
          'targetCefr': 'B1',
          'dailyGoalMinutes': 10,
          'preferredKinds': ['GRAMMAR', 'VOCABULARY', 'READING', 'LISTENING'],
          'version': 1,
        },
        'plan': {
          'id': 'plan-1',
          'date': today,
          'timeZone': 'Asia/Ho_Chi_Minh',
          'version': 1,
          'policyVersion': 'baseline-v1',
          'dailyGoalMinutes': 10,
          'estimatedMinutes': 10,
          'completedCount': 0,
          'totalCount': 0,
          'items': <Json>[],
          'continueLessonId': null,
          'continueAttemptId': null,
        },
        'today': {
          'date': today,
          'dailyGoalMinutes': 10,
          'activeSeconds': 0,
          'goalMet': false,
          'completedLessonCount': 0,
          'completedAttemptCount': 0,
          'hasActivity': false,
          'timeMeasured': true,
        },
        'days': [
          for (var i = 0; i < 7; i++)
            {
              'date': today,
              'dailyGoalMinutes': 10,
              'activeSeconds': 0,
              'goalMet': false,
              'completedLessonCount': 0,
              'completedAttemptCount': 0,
              'hasActivity': false,
              'timeMeasured': true,
            },
        ],
        'totals': {'completedLessonCount': 0, 'activeSeconds': 0},
        'continueLesson': null,
      };
    }
    if (method == 'GET' && path.startsWith('/notifications')) {
      return {
        'items': <Json>[],
        'nextCursor': null,
        'unreadCount': serverUnreadCount,
      };
    }
    if (method == 'GET' && path.startsWith('/vocabulary/summary')) {
      return {
        'totals': {
          'totalWords': 0,
          'rememberedWords': 0,
          'needsReviewWords': 0,
        },
        'decks': <Json>[],
      };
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

class _EmptyNotificationRepo implements NotificationRepository {
  @override
  Future<NotificationPageResult> list({String? cursor, int limit = 20}) async =>
      const NotificationPageResult(items: <AppNotification>[], unreadCount: 0);

  @override
  Future<({AppNotification item, int unreadCount})> markRead(String id) {
    throw UnimplementedError();
  }

  @override
  Future<int> markAllRead() async => 0;

  @override
  Future<int> hide(List<String> ids) async => 0;
}

class _TestLaunchReminderPlatform extends SharedPrefsReminderPlatform {
  _TestLaunchReminderPlatform({super.initialLaunchTarget});

  String? queuedTarget;

  @override
  Future<String?> consumeLaunchTarget() async {
    if (queuedTarget != null) {
      final value = queuedTarget;
      queuedTarget = null;
      return value;
    }
    return super.consumeLaunchTarget();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const updateChannel = MethodChannel('lingoroad/app_update');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Directory cacheDir;
  late List<MethodCall> channelCalls;
  late String installedVersion;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    cacheDir = await Directory.systemTemp.createTemp('lingoroad-app-update-');
    channelCalls = <MethodCall>[];
    installedVersion = '1.0.2';

    messenger.setMockMethodCallHandler(updateChannel, (call) async {
      channelCalls.add(call);
      switch (call.method) {
        case 'getInfo':
          return {
            'version': installedVersion,
            'cacheDirectory': cacheDir.path,
            'abis': ['arm64-v8a'],
          };
        case 'showUpdateNotification':
          return true;
        case 'cancelUpdateNotification':
          return null;
        case 'install':
          return true;
        default:
          return null;
      }
    });
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(updateChannel, null);
    if (await cacheDir.exists()) {
      await cacheDir.delete(recursive: true);
    }
  });

  group('AppUpdateCoordinator & system notification deduplication', () {
    test(
      'pushes OS notification once per version, prompts once per session, and cancels when up-to-date',
      () async {
        final adapter = _FakeGithubAdapter(releaseVersion: '1.10.0');
        final coordinator = AppUpdateCoordinator(
          service: AppUpdateService(dio: Dio()..httpClientAdapter = adapter),
        );
        addTearDown(coordinator.dispose);

        final firstPrompt = await coordinator.checkForUpdates();
        expect(firstPrompt, isTrue);
        expect(coordinator.availableRelease?.version, '1.10.0');
        expect(
          coordinator.availableRelease?.releaseNotes,
          contains('Cải thiện tốc độ tải lộ trình học'),
        );
        expect(coordinator.isUnread, isTrue);

        final notifCalls = channelCalls
            .where((c) => c.method == 'showUpdateNotification')
            .toList();
        expect(notifCalls, hasLength(1));
        expect(notifCalls.single.arguments, {
          'version': '1.10.0',
          'downloadSize': '0.0 MB',
        });

        // Second check in same session does not re-prompt popup or re-send OS notification.
        final secondPrompt = await coordinator.checkForUpdates(force: true);
        expect(secondPrompt, isFalse);
        expect(
          channelCalls.where((c) => c.method == 'showUpdateNotification'),
          hasLength(1),
        );

        // New app session prompts non-mandatory popup again, without re-sending OS notification for 1.10.0.
        final nextSessionCoordinator = AppUpdateCoordinator(
          service: AppUpdateService(dio: Dio()..httpClientAdapter = adapter),
        );
        addTearDown(nextSessionCoordinator.dispose);
        final nextSessionPrompt = await nextSessionCoordinator
            .checkForUpdates();
        expect(nextSessionPrompt, isTrue);
        expect(
          channelCalls.where((c) => c.method == 'showUpdateNotification'),
          hasLength(1),
        );

        // Once user updates to 1.10.0, cancelUpdateNotification is invoked.
        installedVersion = '1.10.0';
        final afterInstallPrompt = await nextSessionCoordinator.checkForUpdates(
          force: true,
        );
        expect(afterInstallPrompt, isFalse);
        expect(nextSessionCoordinator.availableRelease, isNull);
        expect(
          channelCalls.any((c) => c.method == 'cancelUpdateNotification'),
          isTrue,
        );
      },
    );

    test(
      'completes silently when native channel is unmocked in widget tests',
      () async {
        messenger.setMockMethodCallHandler(updateChannel, null);
        final coordinator = AppUpdateCoordinator();
        addTearDown(coordinator.dispose);

        expect(await coordinator.checkForUpdates(), isFalse);
        expect(coordinator.availableRelease, isNull);
        expect(coordinator.isUnread, isFalse);
      },
    );

    test(
      'download resolves cacheDirectory via getInfo even when initialCheck was provided without calling check()',
      () async {
        final adapter = _FakeGithubAdapter(releaseVersion: '1.10.0');
        final freshService = AppUpdateService(
          dio: Dio()..httpClientAdapter = adapter,
        );
        addTearDown(freshService.dispose);

        final release = AppUpdateRelease(
          version: '1.10.0',
          url: Uri.parse(
            'https://github.com/$_repo/releases/download/v1.10.0/LingoRoad-v1.10.0-arm64-v8a-release.apk',
          ),
          size: _FakeGithubAdapter.apkBytes.length,
          sha256: _sha,
        );
        final progress = <int>[];
        final downloaded = await freshService.download(release, progress.add);
        expect(await downloaded.readAsBytes(), _FakeGithubAdapter.apkBytes);
        expect(progress, [100]);
        await freshService.discard(downloaded);
      },
    );
  });

  testWidgets(
    'Flow 1 & 2: auto-prompts non-mandatory AppUpdateDialog, increments bell badge, shows Phiên bản mới in empty NotificationsSheet, and installs on tap',
    (tester) async {
      final api = _EmptyNotificationsFakeApi(serverUnreadCount: 0);
      final session = SessionController(api);
      await session.initialize();

      final adapter = _FakeGithubAdapter(releaseVersion: '1.10.0');
      final coordinator = AppUpdateCoordinator(
        service: _WidgetTestUpdateService(
          dio: Dio()..httpClientAdapter = adapter,
          apkFile: File('${cacheDir.path}/update.apk'),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LearningPreview(
            account: session,
            reminderPlatform: _TestLaunchReminderPlatform(),
            appUpdateCoordinator: coordinator,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // (1) Proactive non-mandatory AppUpdateDialog appears automatically + OS notification sent.
      expect(find.byType(AppUpdateDialog), findsOneWidget);
      expect(find.text('Đã có phiên bản mới'), findsOneWidget);
      expect(find.text('Đang dùng v1.0.2'), findsOneWidget);
      expect(find.textContaining('Bản mới v1.10.0'), findsOneWidget);
      expect(find.text('Để sau'), findsOneWidget);
      expect(find.text('Tải và cài đặt'), findsOneWidget);
      expect(
        channelCalls.where((c) => c.method == 'showUpdateNotification'),
        hasLength(1),
      );

      // User is NOT forced to update: tapping "Để sau" closes popup cleanly.
      await tester.tap(find.text('Để sau'));
      await tester.pumpAndSettle();
      expect(find.byType(AppUpdateDialog), findsNothing);

      // Home notification bell badge displays 1 (even though server notifications = 0).
      expect(find.byKey(const Key('homeNotificationBadge')), findsOneWidget);
      expect(find.text('1'), findsOneWidget);

      // (2) Opening NotificationsSheet shows "Phiên bản mới" section even when server list is empty.
      await tester.tap(find.byKey(const Key('homeNotificationButton')));
      await tester.pumpAndSettle();

      expect(find.byType(NotificationsSheet), findsOneWidget);
      expect(find.text('Phiên bản mới'), findsOneWidget);
      expect(find.text('Đã có phiên bản mới v1.10.0'), findsOneWidget);
      expect(
        find.textContaining(
          'Đang dùng v1.0.2 · 0.0 MB. Bấm để tải và cài đặt phiên bản mới.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('appUpdateUnreadDot')), findsOneWidget);
      expect(
        find.byKey(const Key('appUpdateSheetInstallButton')),
        findsOneWidget,
      );
      expect(find.text('Chưa có thông báo nào'), findsOneWidget);

      // Tapping "Cài đặt ngay" marks update read and opens AppUpdateDialog immediately.
      await tester.tap(find.byKey(const Key('appUpdateSheetInstallButton')));
      await tester.pumpAndSettle();

      expect(find.byType(AppUpdateDialog), findsOneWidget);
      expect(coordinator.isUnread, isFalse);

      // Tapping "Tải và cài đặt" cancels OS notification, downloads APK, and invokes native install.
      await tester.tap(find.byKey(const Key('appUpdatePrimaryButton')));
      await tester.pumpAndSettle();

      expect(
        channelCalls.any((c) => c.method == 'cancelUpdateNotification'),
        isTrue,
      );
      expect(
        channelCalls.any(
          (c) =>
              c.method == 'install' &&
              (c.arguments as Map)['version'] == '1.10.0',
        ),
        isTrue,
      );

      // Close dialog and verify unread dot is cleared while notice card remains visible in sheet.
      await tester.tap(find.byKey(const Key('appUpdateDismissButton')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('appUpdateUnreadDot')), findsNothing);
      expect(find.text('Đã có phiên bản mới v1.10.0'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      coordinator.dispose();
      session.dispose();
    },
  );

  testWidgets(
    'NotificationsSheet markAllRead clears update unread state without hiding update card and fits 320x640',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = NotificationController(
        repository: _EmptyNotificationRepo(),
        accountId: 'acc-1',
      );
      addTearDown(controller.dispose);

      var markedCallbackCount = 0;
      final sampleRelease = AppUpdateRelease(
        version: '1.12.0',
        url: Uri.parse(
          'https://github.com/$_repo/releases/download/v1.12.0/LingoRoad-v1.12.0-arm64-v8a-release.apk',
        ),
        size: 18 * 1024 * 1024,
        sha256: _sha,
      );
      controller.setAppUpdateState(
        update: (currentVersion: '1.0.10', release: sampleRelease),
        isUnread: true,
        onMarkRead: () => markedCallbackCount++,
      );
      expect(controller.unreadCount, 1);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: NotificationsSheet(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('appUpdateUnreadDot')), findsOneWidget);
      expect(find.byKey(const Key('notificationsMarkAllRead')), findsOneWidget);

      await tester.tap(find.byKey(const Key('notificationsMarkAllRead')));
      await tester.pumpAndSettle();

      expect(controller.unreadCount, 0);
      expect(markedCallbackCount, 1);
      expect(find.byKey(const Key('appUpdateUnreadDot')), findsNothing);
      expect(find.text('Đã có phiên bản mới v1.12.0'), findsOneWidget);
    },
  );

  testWidgets(
    'Flow 3: tapping system notification (consumeLaunchTarget == APP_UPDATE) opens single AppUpdateDialog immediately',
    (tester) async {
      final api = _EmptyNotificationsFakeApi(serverUnreadCount: 0);
      final session = SessionController(api);
      await session.initialize();

      final adapter = _FakeGithubAdapter(releaseVersion: '1.10.0');
      final coordinator = AppUpdateCoordinator(
        service: AppUpdateService(dio: Dio()..httpClientAdapter = adapter),
      );
      final reminderPlatform = _TestLaunchReminderPlatform(
        initialLaunchTarget: 'APP_UPDATE',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LearningPreview(
            account: session,
            reminderPlatform: reminderPlatform,
            appUpdateCoordinator: coordinator,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Opens exactly one AppUpdateDialog immediately upon launch from OS notification.
      expect(find.byType(AppUpdateDialog), findsOneWidget);
      expect(find.text('Đã có phiên bản mới'), findsOneWidget);
      expect(find.text('Tải và cài đặt'), findsOneWidget);
      expect(coordinator.isUnread, isFalse);

      // Dismiss dialog, then simulate tapping OS notification again while app resumes from background.
      await tester.tap(find.byKey(const Key('appUpdateDismissButton')));
      await tester.pumpAndSettle();
      expect(find.byType(AppUpdateDialog), findsNothing);

      reminderPlatform.queuedTarget = 'APP_UPDATE';
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.byType(AppUpdateDialog), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      coordinator.dispose();
      session.dispose();
    },
  );
}
