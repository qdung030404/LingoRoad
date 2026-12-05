import '../../core/api/api_client.dart';
import 'notification_models.dart';

InAppBannerMessage buildDailyGoalMetBanner({
  required String date,
  int? dailyGoalMinutes,
}) {
  final minutes = dailyGoalMinutes ?? 10;
  return InAppBannerMessage(
    dedupeKey: 'daily_goal_met:$date',
    type: AppNotificationType.dailyGoalMet,
    title: 'Hoàn thành mục tiêu hôm nay!',
    body: 'Bạn đã đạt $minutes phút học tập hôm nay. Chạm để xem lộ trình.',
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
  final kindLabel = switch (kind) {
    'READING' => 'Đọc hiểu',
    'LISTENING' => 'Nghe hiểu',
    'GRAMMAR' => 'Ngữ pháp',
    'VOCABULARY' => 'Từ vựng',
    _ => 'Kỹ năng',
  };
  return InAppBannerMessage(
    dedupeKey: 'skill_level:$attemptId',
    type: AppNotificationType.skillLevelChanged,
    title: isUp ? 'Thăng hạng $kindLabel $to!' : 'Điều chỉnh mức $kindLabel',
    body: from.isNotEmpty && to.isNotEmpty
        ? 'Mức đề xuất $kindLabel vừa chuyển từ $from sang $to.'
        : 'Mức luyện tập đề xuất của bạn vừa được cập nhật.',
    targetType: AppNotificationTargetType.profile,
    targetPayload: Map<String, dynamic>.from(levelChange),
  );
}

InAppBannerMessage buildLevelUpReadyBanner({
  required Json levelUpReady,
}) {
  final fromCefr = levelUpReady['fromCefr']?.toString() ?? '';
  final toCefr = levelUpReady['toCefr']?.toString() ?? '';
  return InAppBannerMessage(
    dedupeKey: 'level_up_ready:$fromCefr:$toCefr',
    type: AppNotificationType.levelUpReady,
    title: 'Sẵn sàng nâng bậc $toCefr!',
    body: 'Bạn đã đạt ≥ 80% bài học bậc $fromCefr. Chạm để bắt đầu đánh giá 4 kỹ năng.',
    targetType: AppNotificationTargetType.levelUp,
    targetPayload: Map<String, dynamic>.from(levelUpReady),
  );
}
