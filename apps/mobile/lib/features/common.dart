import 'package:flutter/material.dart';
import '../core/api/api_client.dart';
import '../core/l10n/app_localizations.dart';
import '../core/l10n/l10n_keys.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../shared/app_button.dart';

String errorMessage(Object error, [AppLocalizations? l10n]) {
  final AppLocalizations resolved = l10n ?? AppLocalizations.current;
  if (error is! ApiFailure) {
    return resolved.tr(L10nKeys.errorsApiGeneric);
  }
  if (error.l10nKey != null) {
    return resolved.tr(error.l10nKey!, args: error.params);
  }
  return error.message;
}

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final child in children)
                Padding(
                  padding: AppSpacing.bottom16,
                  child: child,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class ErrorNotice extends StatelessWidget {
  const ErrorNotice(this.message, {super.key, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        liveRegion: true,
        child: Text(
          message,
          style: AppTextStyles.custom(
            color: Theme.of(context).colorScheme.error,
            fontFamilyName: null,
            fallback: null,
          ),
        ),
      ),
      if (onRetry != null)
        TextButton(
          onPressed: onRetry,
          child: Text(context.tr(L10nKeys.commonActionsRetry)),
        ),
    ],
  );
}

String? requiredName(String? value, [AppLocalizations? l10n]) =>
    (value?.trim().length ?? 0) < 2 || value!.trim().length > 100
    ? (l10n ?? AppLocalizations.current).tr(L10nKeys.errorsValidationNameLength)
    : null;
String? validEmail(String? value, [AppLocalizations? l10n]) =>
    !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value?.trim() ?? '')
    ? (l10n ?? AppLocalizations.current).tr(L10nKeys.errorsValidationInvalidEmail)
    : null;
String? validPassword(String? value, [AppLocalizations? l10n]) =>
    value == null ||
        value.length < 8 ||
        value.length > 64 ||
        !RegExp(r'[a-z]').hasMatch(value) ||
        !RegExp(r'\d').hasMatch(value)
    ? (l10n ?? AppLocalizations.current).tr(
        L10nKeys.errorsValidationInvalidPassword,
      )
    : null;

class BrandHeading extends StatelessWidget {
  const BrandHeading({
    super.key,
    required this.title,
    required this.description,
    this.icon = Icons.route_rounded,
  });
  final String title;
  final String description;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 60, color: Theme.of(context).colorScheme.primary),
      AppSpacing.gapH24,
      Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
      AppSpacing.gapH12,
      Text(description, style: Theme.of(context).textTheme.bodyLarge),
    ],
  );
}

Widget primary(String text, VoidCallback? action, {bool busy = false}) =>
    CustomAppButton(text: text, onPressed: action, isLoading: busy);
