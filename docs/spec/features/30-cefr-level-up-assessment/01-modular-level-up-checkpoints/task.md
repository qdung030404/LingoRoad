# TASK: Feature 30-01 — Triển khai Đánh giá Nâng bậc CEFR 4 Chặng

## Checklist Hoàn thành
- [x] Mở rộng Prisma schema (`UserProfile.currentCefr*`, `LevelUpSession`, `LevelUpStage`, enum `NotificationType` & `NotificationTargetType`) và tạo migration + backfill an toàn.
- [x] Bổ sung bộ đề Reading MC chuẩn A1–C2 (`seed-cefr-reading-mc.data.ts`, tích hợp vào `seed-cefr-bank.ts`).
- [x] Xây dựng Backend `LevelUpModule` (`level-up.policy.ts`, `level-up.dto.ts`, `level-up-stage.helper.ts`, `level-up.service.ts`, `level-up.controller.ts`, `level-up.module.ts`) và đăng ký trong `AppModule`.
- [x] Tích hợp vào `ProfileService`, `PlanningService`, `planning-queries.helper.ts`, `planning-activity.helpers.ts`, `planning-plan-builder.helpers.ts`, và `LearningService`.
- [x] Xây dựng Mobile `features/level_up/` (`level_up_models.dart`, `level_up_repository.dart`, `level_up_controller.dart`, `level_up_milestone_banner.dart`, `level_up_hub_page.dart`, `level_up_mcq_stage_page.dart`, `level_up_speaking_stage_page.dart`, `level_up_writing_stage_page.dart`, `level_up_result_page.dart`).
- [x] Tích hợp vào `SessionController`, `NotificationModels` & banners, `HomeDashboard`, `ProgressDashboard`, `CefrMilestoneDetailPage`, `LearningPreview`, và `ProfilePage`.
- [x] Viết unit test Backend (`level-up.policy.spec.ts`, `level-up.service.spec.ts`) và widget test Mobile (`level_up_flow_test.dart`).
- [x] Cập nhật đặc tả `docs/spec/features/30-cefr-level-up-assessment/`, `docs/spec/README.md` và `docs/spec/domain/04-learning-path-sequencing.md`.
