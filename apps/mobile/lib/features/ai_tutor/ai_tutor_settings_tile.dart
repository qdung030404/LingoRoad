import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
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
      builder: (context, enabled, _) => Semantics(
        toggled: enabled,
        label: context.tr('ai_tutor.settings.title'),
        child: InkWell(
          onTap: () => onToggle(!enabled),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: AppSpacing.inputPadding,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.primary25,
                      borderRadius: AppRadius.cardSm,
                    ),
                    alignment: Alignment.center,
                    child: const FigmaAsset('brand/logo', size: 26),
                  ),
                  AppSpacing.gapW13,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context.tr('ai_tutor.settings.title'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: designText(
                            16.5,
                            weight: FontWeight.w600,
                            color: ProfilePalette.ink,
                          ),
                        ),
                        AppSpacing.gapH3,
                        Text(
                          context.tr('ai_tutor.settings.subtitle'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: designText(14, color: ProfilePalette.muted),
                        ),
                      ],
                    ),
                  ),
                  AppSpacing.gapW10,
                  switchBuilder(enabled),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
