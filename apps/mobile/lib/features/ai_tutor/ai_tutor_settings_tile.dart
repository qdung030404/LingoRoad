import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import '../profile/profile_constants.dart';

class AiTutorSettingsTile extends StatelessWidget {
  const AiTutorSettingsTile({
    super.key,
    required this.enabledListenable,
    required this.onToggle,
    required this.switchBuilder,
  });

  final ValueListenable<bool> enabledListenable;
  final ValueChanged<bool> onToggle;
  final Widget Function(bool enabled) switchBuilder;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: enabledListenable,
      builder: (context, enabled, _) => InkWell(
        onTap: () => onToggle(!enabled),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.primary50,
                  borderRadius: AppRadius.cardSm,
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  size: 20,
                  color: AppColors.primary700,
                ),
              ),
              AppSpacing.gapSm,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Trợ lý AI nổi (Chatbot)',
                      style: designText(
                        15,
                        weight: FontWeight.w600,
                        color: ProfilePalette.ink,
                      ),
                    ),
                    AppSpacing.gapXs,
                    Text(
                      'Hiện bong bóng hỗ trợ học tập trên các tab chính',
                      style: designText(12, color: ProfilePalette.muted),
                    ),
                  ],
                ),
              ),
              AppSpacing.gapSm,
              switchBuilder(enabled),
            ],
          ),
        ),
      ),
    );
  }
}
