import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import 'notification_models.dart';

InAppBannerMessage buildDailyGoalMetBanner({
  required String date,
  int? dailyGoalMinutes,
}) {
  final minutes = dailyGoalMinutes ?? 10;
  final l10n = AppLocalizations.current;
  return InAppBannerMessage(
    dedupeKey: 'daily_goal_met:$date',
    type: AppNotificationType.dailyGoalMet,
    title: l10n.tr('notifications.banners.dailyGoalMetTitle'),
    body: l10n.tr(
      'notifications.banners.dailyGoalMetBody',
      args: <String, Object?>{'minutes': minutes},
    ),
    targetType: AppNotificationTargetType.dailyPlan,
    targetPayload: {'date': date},
  );
}

InAppBannerMessage buildSkillLevelChangedBanner({
  required String attemptId,
  required Json levelChange,
}) {
  final to = levelChange['to']?.toString() ?? '';
  final from = levelChange['from']?.toString() ?? '';
  final direction = levelChange['direction']?.toString() ?? 'UP';
  final isUp = direction == 'UP';
  final kind = levelChange['kind']?.toString() ?? 'READING';
  final l10n = AppLocalizations.current;
  final kindLabel = switch (kind) {
    'READING' => l10n.tr('notifications.banners.skillReading'),
    'LISTENING' => l10n.tr('notifications.banners.skillListening'),
    'GRAMMAR' => l10n.tr('notifications.banners.skillGrammar'),
    'VOCABULARY' => l10n.tr('notifications.banners.skillVocabulary'),
    _ => l10n.tr('notifications.banners.skillDefault'),
  };
  return InAppBannerMessage(
    dedupeKey: 'skill_level:$attemptId',
    type: AppNotificationType.skillLevelChanged,
    title: isUp
        ? l10n.tr(
            'notifications.banners.skillLevelUpTitle',
            args: <String, Object?>{'skill': kindLabel, 'to': to},
          )
        : l10n.tr(
            'notifications.banners.skillLevelAdjustTitle',
            args: <String, Object?>{'skill': kindLabel},
          ),
    body: from.isNotEmpty && to.isNotEmpty
        ? l10n.tr(
            'notifications.banners.skillLevelChangedBody',
            args: <String, Object?>{
              'skill': kindLabel,
              'from': from,
              'to': to,
            },
          )
        : l10n.tr('notifications.banners.skillLevelUpdatedBody'),
    targetType: AppNotificationTargetType.profile,
    targetPayload: Map<String, dynamic>.from(levelChange),
  );
}

InAppBannerMessage buildLevelUpReadyBanner({
  required Json levelUpReady,
}) {
  final fromCefr = levelUpReady['fromCefr']?.toString() ?? '';
  final toCefr = levelUpReady['toCefr']?.toString() ?? '';
  final l10n = AppLocalizations.current;
  return InAppBannerMessage(
    dedupeKey: 'level_up_ready:$fromCefr:$toCefr',
    type: AppNotificationType.levelUpReady,
    title: l10n.tr(
      'notifications.banners.levelUpReadyTitle',
      args: <String, Object?>{'toCefr': toCefr},
    ),
    body: l10n.tr(
      'notifications.banners.levelUpReadyBody',
      args: <String, Object?>{'fromCefr': fromCefr},
    ),
    targetType: AppNotificationTargetType.levelUp,
    targetPayload: Map<String, dynamic>.from(levelUpReady),
  );
}
