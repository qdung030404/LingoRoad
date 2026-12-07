import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import 'ai_tutor_models.dart';
import 'ai_tutor_offline_assist.dart';

class TutorRoleplayScenarioChoiceCard extends StatelessWidget {
  const TutorRoleplayScenarioChoiceCard({
    super.key,
    required this.onChooseScenario,
  });

  final void Function(String code, String label) onChooseScenario;

  @override
  Widget build(BuildContext context) {
    const items = <(String, String, IconData)>[
      ('HOTEL_CHECKIN', 'Nhận phòng khách sạn', Icons.hotel_outlined),
      ('JOB_INTERVIEW', 'Phỏng vấn xin việc', Icons.work_outline_rounded),
      ('RESTAURANT_ORDER', 'Gọi món nhà hàng', Icons.restaurant_outlined),
      ('OFFICE_MEETING', 'Trao đổi đồng nghiệp', Icons.groups_outlined),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final (code, label, icon) in items)
            Material(
              color: AppColors.grey0,
              shape: const StadiumBorder(
                side: BorderSide(color: AppColors.grey200),
              ),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onChooseScenario(code, label),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: AppColors.primary25,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, size: 14, color: AppColors.primary700),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        label,
                        style: designText(
                          13,
                          weight: FontWeight.w600,
                          color: AppColors.grey900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class TutorRoleplayCardView extends StatefulWidget {
  const TutorRoleplayCardView({
    super.key,
    required this.card,
    this.onSendReply,
  });

  final TutorRoleplayCard card;
  final ValueChanged<String>? onSendReply;

  @override
  State<TutorRoleplayCardView> createState() => _TutorRoleplayCardViewState();
}

class _TutorRoleplayCardViewState extends State<TutorRoleplayCardView> {
  bool _showTranslation = false;

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    return Container(
      key: const Key('tutorRoleplayCard'),
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.grey100),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _rpPill(card.scenarioTitle, AppColors.primary25, AppColors.primary700),
              _rpPill(
                '${card.aiRole} ↔ ${card.learnerRole}',
                AppColors.grey25,
                AppColors.grey800,
                AppColors.grey200,
              ),
            ],
          ),
          if (card.correctionVi.trim().isNotEmpty ||
              card.betterEn.trim().isNotEmpty) ...[
            AppSpacing.gapSm,
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.warning0,
                borderRadius: AppRadius.cardSm,
                border: Border.all(color: AppColors.warning25),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (card.correctionVi.trim().isNotEmpty)
                    Text(
                      'Góp ý nhẹ: ${card.correctionVi}',
                      style: designText(12.5, color: AppColors.grey900),
                    ),
                  if (card.betterEn.trim().isNotEmpty)
                    ContextualLookupText.plain(
                      'Gợi ý chuẩn hơn: "${card.betterEn}"',
                      style: designText(
                        12.5,
                        weight: FontWeight.w700,
                        color: AppColors.primary800,
                      ),
                    ),
                ],
              ),
            ),
          ],
          AppSpacing.gapSm,
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.grey25,
              borderRadius: AppRadius.cardSm,
              border: Border.all(color: AppColors.grey100),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${card.aiRole}:',
                  style: designText(
                    11.5,
                    weight: FontWeight.w700,
                    color: AppColors.primary700,
                  ),
                ),
                const SizedBox(height: 3),
                ContextualLookupText.plain(
                  card.aiReplyEn,
                  style: designText(
                    14.5,
                    weight: FontWeight.w600,
                    color: AppColors.grey900,
                    height: 1.45,
                  ),
                ),
                if (card.aiReplyVi.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () =>
                        setState(() => _showTranslation = !_showTranslation),
                    child: Text(
                      _showTranslation ? 'Ẩn dịch nghĩa' : 'Xem dịch nghĩa',
                      style: designText(
                        12,
                        weight: FontWeight.w600,
                        color: AppColors.primary700,
                      ),
                    ),
                  ),
                  if (_showTranslation) ...[
                    const SizedBox(height: 4),
                    Text(
                      card.aiReplyVi,
                      style: designText(13, color: AppColors.grey700),
                    ),
                  ],
                ] else
                  AiTutorInlineOfflineTranslateToggle(
                    englishText: card.aiReplyEn,
                  ),
              ],
            ),
          ),
          AiTutorOfflineKeywordStrip(
            englishText: '${card.aiReplyEn} ${card.betterEn}'.trim(),
          ),
          if (card.suggestedRepliesEn.isNotEmpty &&
              widget.onSendReply != null) ...[
            AppSpacing.gapSm,
            Text(
              'Gợi ý đáp lại nhanh (hoặc tự gõ vào ô chat):',
              style: designText(12, color: AppColors.grey600),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final sample in card.suggestedRepliesEn)
                  Material(
                    color: AppColors.grey0,
                    shape: const StadiumBorder(
                      side: BorderSide(color: AppColors.primary200),
                    ),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => widget.onSendReply!(sample),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        child: Text(
                          sample,
                          style: designText(
                            12.5,
                            weight: FontWeight.w600,
                            color: AppColors.primary800,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

Widget _rpPill(String text, Color bg, Color fg, [Color? border]) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
  decoration: BoxDecoration(
    color: bg,
    borderRadius: AppRadius.pill,
    border: border == null ? null : Border.all(color: border),
  ),
  child: Text(text, style: designText(12, weight: FontWeight.w600, color: fg)),
);
