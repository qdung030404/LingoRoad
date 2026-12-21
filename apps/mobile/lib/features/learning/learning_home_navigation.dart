import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_radius.dart';
import '../../shared/app_button.dart';

/// Each learner navigator owns its Home callback so results can return to
/// the existing Home tab, including when a lesson was opened from another tab.
class LearningHomeNavigation {
  static final _handlers = Expando<VoidCallback>();

  static VoidCallback register(NavigatorState navigator, VoidCallback onHome) {
    _handlers[navigator] = onHome;
    return () {
      if (identical(_handlers[navigator], onHome)) {
        _handlers[navigator] = null;
      }
    };
  }

  static bool hasHome(BuildContext context) =>
      _handlers[Navigator.of(context)] != null;

  static void go(BuildContext context) {
    final navigator = Navigator.of(context);
    final onHome = _handlers[navigator];
    if (onHome != null) {
      onHome();
    } else {
      navigator.popUntil((route) => route.isFirst);
    }
  }
}

class ResultHomeButton extends StatelessWidget {
  const ResultHomeButton({
    super.key = const Key('resultHomeButton'),
    this.enabled = true,
    this.isSecondary = false,
    this.onPressed,
  });
  final bool enabled, isSecondary;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => CustomAppButton(
    text: context.tr('learning.practice.backHome'),
    icon: const Icon(Icons.home_outlined, size: 20),
    fontSize: 15,
    borderRadius: AppRadius.pill,
    isSecondary: isSecondary,
    onPressed: enabled
        ? onPressed ?? () => LearningHomeNavigation.go(context)
        : null,
  );
}
