import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shadows.dart';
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
                decoration: BoxDecoration(
                  color: AppColors.grey0,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary200,
                    width: 1.5,
                  ),
                  boxShadow: AppShadows.level1,
                ),
                child: const ClipOval(
                  child: ColoredBox(
                    color: AppColors.grey0,
                    child: Center(
                      child: FigmaAsset('brand/logo', size: 28),
                    ),
                  ),
                ),
              ),
              AppSpacing.gapSm,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Trợ lý LingoRoad nổi (Chatbot)',
                      style: designText(
                        15,
                        weight: FontWeight.w600,
                        color: ProfilePalette.ink,
                      ),
                    ),
                    AppSpacing.gapXs,
                    Text(
                      'Hiện bong bóng hỗ trợ học tập trên các màn hình học',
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
