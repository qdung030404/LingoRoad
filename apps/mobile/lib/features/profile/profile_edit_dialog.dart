import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/figma_widgets.dart';
import '../common.dart';
import 'profile_constants.dart';

class ProfileEditDialog extends StatelessWidget {
  const ProfileEditDialog({
    super.key,
    required this.title,
    required this.closeKey,
    required this.onClose,
    required this.body,
    required this.action,
    this.scrollController,
  });

  final String title;
  final Key closeKey;
  final VoidCallback? onClose;
  final Widget body;
  final Widget action;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: ProfilePalette.paper,
    surfaceTintColor: AppColors.transparent,
    insetPadding: AppSpacing.allMd,
    constraints: const BoxConstraints(maxWidth: 400),
    shape: RoundedRectangleBorder(
      borderRadius: AppRadius.sheetMdRadius,
      side: AppBorders.hairlineSide(),
    ),
    child: Padding(
      padding: AppSpacing.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: designHeading(
                      AppTextSizes.headline,
                      color: ProfilePalette.ink,
                    ),
                  ),
                ),
              ),
              IconButton(
                key: closeKey,
                tooltip: context.tr('profile.editName.closeTooltip'),
                onPressed: onClose,
                icon: const Icon(
                  Icons.close_rounded,
                  color: ProfilePalette.ink,
                ),
              ),
            ],
          ),
          Flexible(
            child: SingleChildScrollView(
              controller: scrollController,
              padding: AppSpacing.only(
                top: AppSpacing.xs,
                bottom: AppSpacing.s12,
              ),
              child: body,
            ),
          ),
          action,
        ],
      ),
    ),
  );
}

class ProfileNameEditDialog extends StatefulWidget {
  const ProfileNameEditDialog({
    super.key,
    required this.initialName,
    required this.onSave,
  });

  final String initialName;
  final Future<void> Function(String name) onSave;

  @override
  State<ProfileNameEditDialog> createState() => _ProfileNameEditDialogState();
}

class _ProfileNameEditDialogState extends State<ProfileNameEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.initialName);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(_controller.text.trim());
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = errorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(borderRadius: AppRadius.controlSmRadius);
    return PopScope<void>(
      canPop: !_saving,
      child: ProfileEditDialog(
        title: context.tr('profile.editName.title'),
        closeKey: const Key('cancelEditNameButton'),
        onClose: _saving ? null : () => Navigator.of(context).pop(),
        body: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('profile.editName.label'),
                style: designText(AppTextSizes.base, weight: FontWeight.w600),
              ),
              AppSpacing.gapH6,
              TextFormField(
                key: const Key('profileNameInput'),
                controller: _controller,
                enabled: !_saving,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                validator: requiredName,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.grey50,
                  contentPadding: AppSpacing.all12,
                  border: border,
                  enabledBorder: border.copyWith(
                    borderSide: AppBorders.hairlineSide(),
                  ),
                  focusedBorder: border.copyWith(
                    borderSide: AppBorders.side(AppColors.primary, width: 1.5),
                  ),
                  errorBorder: border.copyWith(
                    borderSide: AppBorders.errorSide,
                  ),
                  focusedErrorBorder: border.copyWith(
                    borderSide: AppBorders.errorSide,
                  ),
                  errorText: _error,
                  errorMaxLines: 3,
                ),
              ),
            ],
          ),
        ),
        action: FilledButton(
          key: const Key('saveEditNameButton'),
          style: FilledButton.styleFrom(
            backgroundColor: ProfilePalette.ink,
            foregroundColor: ProfilePalette.paper,
            minimumSize: const Size.fromHeight(48),
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadius.controlSmRadius,
            ),
          ),
          onPressed: _saving ? null : _save,
          child: Text(
            _saving
                ? context.tr('profile.editName.saving')
                : context.tr('profile.editName.saveButton'),
          ),
        ),
      ),
    );
  }
}
