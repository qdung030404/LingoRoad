import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'figma_widgets.dart' show designText;

void showAppFeedback(
  BuildContext context,
  String message, {
  IconData icon = Icons.info_outline_rounded,
  bool success = false,
  double bottomInset = 0,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  final color = success ? AppColors.primary800 : AppColors.grey900;
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        persist: false,
        duration: const Duration(seconds: 4),
        backgroundColor: success ? AppColors.primary50 : AppColors.surfaceLight,
        elevation: 5,
        margin: EdgeInsets.fromLTRB(16, 0, 16, bottomInset + 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.grey100),
        ),
        content: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: designText(14, color: color, weight: FontWeight.w600),
              ),
            ),
          ],
        ),
        action: actionLabel != null && onAction != null
            ? SnackBarAction(
                label: actionLabel,
                textColor: AppColors.primary800,
                onPressed: onAction,
              )
            : null,
      ),
    );
}
