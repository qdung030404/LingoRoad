part of 'profile_page.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key, required this.session});
  final SessionController session;
  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final form = GlobalKey<FormState>();
  final oldPassword = TextEditingController();
  final newPassword = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    oldPassword.dispose();
    newPassword.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.session.api.request(
        'POST',
        '/auth/change-password',
        data: {
          'oldPassword': oldPassword.text,
          'newPassword': newPassword.text,
        },
      );
      await widget.session.logout();
    } catch (e) {
      if (mounted) setState(() => error = errorMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FigmaPage(
    title: context.tr('profile.password.title'),
    color: ProfilePalette.background,
    titleStyle: designText(
      19,
      weight: FontWeight.w700,
      color: ProfilePalette.ink,
    ).copyWith(letterSpacing: -0.6),
    child: Form(
      key: form,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: AppSpacing.fromLTRB(
              AppSpacing.md,
              AppSpacing.s12,
              AppSpacing.md,
              AppSpacing.lg,
            ),
            child: Container(
              padding: AppSpacing.allMd,
              decoration: BoxDecoration(
                color: ProfilePalette.paper,
                borderRadius: AppRadius.cardRadius,
                border: AppBorders.solid(ProfilePalette.heroBorder),
                boxShadow: AppShadows.single(
                  color: ProfilePalette.heroShadow,
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: ProfilePalette.skillAdaptiveBg,
                          borderRadius: AppRadius.smRadius,
                        ),
                        alignment: Alignment.center,
                        child: const ConceptSvgIcon(
                          ConceptGlyph.lock,
                          size: 18,
                          color: ProfilePalette.accent,
                        ),
                      ),
                      AppSpacing.gapW12,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('profile.password.cardTitle'),
                              style: designHeading(
                                AppTextSizes.xl,
                                color: ProfilePalette.ink,
                              ),
                            ),
                            AppSpacing.gapH4,
                            Text(
                              context.tr('profile.password.cardSubtitle'),
                              style: designText(
                                AppTextSizes.md,
                                color: ProfilePalette.muted,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  AppSpacing.gapH16,
                  CustomAppTextField(
                    label: context.tr('profile.password.currentLabel'),
                    controller: oldPassword,
                    isPassword: true,
                    enabled: !busy,
                    validator: (value) => value == null || value.isEmpty
                        ? context.tr('profile.password.currentRequired')
                        : null,
                  ),
                  AppSpacing.gapH14,
                  CustomAppTextField(
                    label: context.tr('profile.password.newLabel'),
                    controller: newPassword,
                    isPassword: true,
                    enabled: !busy,
                    validator: validPassword,
                  ),
                  if (error != null) ...[
                    AppSpacing.gapH12,
                    ErrorNotice(error!),
                  ],
                  AppSpacing.gapH16,
                  SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ProfilePalette.ink,
                        foregroundColor: AppColors.white,
                        elevation: 0,
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.controlSmRadius,
                        ),
                      ),
                      onPressed: busy ? null : submit,
                      child: busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : Text(
                              context.tr('profile.password.submitButton'),
                              style: designText(
                                AppTextSizes.lg,
                                weight: FontWeight.w700,
                                color: AppColors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

