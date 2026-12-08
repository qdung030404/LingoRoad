import 'package:flutter/material.dart';
import '../core/api/api_client.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../shared/app_button.dart';

String errorMessage(Object error) =>
    error is ApiFailure ? error.message : 'Có lỗi xảy ra. Vui lòng thử lại.';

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
        TextButton(onPressed: onRetry, child: const Text('Thử lại')),
    ],
  );
}

String? requiredName(String? value) =>
    (value?.trim().length ?? 0) < 2 || value!.trim().length > 100
    ? 'Họ tên cần từ 2 đến 100 ký tự.'
    : null;
String? validEmail(String? value) =>
    !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value?.trim() ?? '')
    ? 'Nhập địa chỉ email hợp lệ.'
    : null;
String? validPassword(String? value) =>
    value == null ||
        value.length < 8 ||
        value.length > 64 ||
        !RegExp(r'[a-z]').hasMatch(value) ||
        !RegExp(r'\d').hasMatch(value)
    ? 'Mật khẩu 8–64 ký tự, có chữ thường và số.'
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
