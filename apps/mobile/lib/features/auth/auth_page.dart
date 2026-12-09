import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/app_text_field.dart';
import '../../shared/figma_widgets.dart';
import '../common.dart';
import 'session_controller.dart';
import 'welcome_page.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.session});
  final SessionController session;
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool emailOpen = false;
  bool googleBusy = false;
  String? _lastError;
  Future<void> google() async {
    if (googleBusy || emailOpen) return;
    setState(() => googleBusy = true);
    try {
      await widget.session.authenticateWithGoogle();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorMessage(e))));
      }
    } finally {
      if (mounted) setState(() => googleBusy = false);
    }
  }

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSessionChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.session.error != null && !emailOpen) {
        _showErrorSnackBar(widget.session.error!);
      }
    });
  }

  @override
  void didUpdateWidget(AuthPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_onSessionChanged);
      widget.session.addListener(_onSessionChanged);
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    final error = widget.session.error;
    if (error == null) _lastError = null;
    if (error != null && error != _lastError && mounted && !emailOpen) {
      _showErrorSnackBar(error);
    }
  }

  void _showErrorSnackBar(String message) {
    _lastError = message;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error100,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> openEmail() async {
    if (emailOpen || googleBusy || widget.session.isAuthenticatingGoogle) {
      return;
    }
    emailOpen = true;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    try {
      await Navigator.of(context).push<void>(
        PageRouteBuilder<void>(
          opaque: false,
          barrierColor: AppColors.scrimDark,
          barrierDismissible: false,
          transitionDuration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 340),
          reverseTransitionDuration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 260),
          pageBuilder: (context, animation, secondaryAnimation) => Padding(
            padding: AppSpacing.only(
              top: MediaQuery.paddingOf(context).top + AppSpacing.s12,
            ),
            child: ClipRRect(
              key: const Key('authSheet'),
              borderRadius: AppRadius.bottomSheetRadius,
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: _EmailAuthPage(session: widget.session),
              ),
            ),
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curve = CurveTween(
              curve: animation.status == AnimationStatus.reverse
                  ? Curves.easeInCubic
                  : Curves.easeOutCubic,
            );
            return SlideTransition(
              position: animation.drive(
                Tween(begin: const Offset(0, 1), end: Offset.zero).chain(curve),
              ),
              child: child,
            );
          },
        ),
      );
    } finally {
      emailOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) => WelcomePage(
    onEmail: openEmail,
    onLogout: widget.session.logout,
    onGoogle: google,
    authBusy: googleBusy || widget.session.isAuthenticatingGoogle,
  );
}

class _EmailAuthPage extends StatefulWidget {
  const _EmailAuthPage({required this.session});
  final SessionController session;

  @override
  State<_EmailAuthPage> createState() => _EmailAuthPageState();
}

class _EmailAuthPageState extends State<_EmailAuthPage> {
  bool register = false;
  bool busy = false;
  String? error;
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmation = TextEditingController();
  Future<void> resetPassword() async {
    final address = email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(address)) {
      setState(
        () => error = context.tr('auth.email.resetInvalidEmail'),
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.session.resetPassword(address);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('auth.email.resetSentNotice')),
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => error = errorMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  void switchMode(bool next) => setState(() {
    register = next;
    error = null;
    password.clear();
    confirmation.clear();
  });
  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.session.authenticate(
        email: email.text,
        password: password.text,
        name: register ? name.text : null,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => error = errorMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final overlayStyle = SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: AppColors.transparent,
      systemNavigationBarColor: AppColors.grey5,
      systemNavigationBarDividerColor: AppColors.grey5,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarContrastEnforced: false,
    );
    return PopScope(
      canPop: !busy,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlayStyle,
        child: Scaffold(
          backgroundColor: AppColors.grey5,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: AppColors.grey5,
            foregroundColor: AppColors.grey900,
            surfaceTintColor: AppColors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            systemOverlayStyle: overlayStyle,
            toolbarHeight: 56,
            centerTitle: true,
            title: Text(
              context.tr(
                register
                    ? 'auth.email.registerTitle'
                    : 'auth.email.loginTitle',
              ),
              style: designText(AppTextSizes.title, weight: FontWeight.w600),
            ),
            leadingWidth: 112,
            leading: TextButton(
              onPressed: busy ? null : () => Navigator.of(context).maybePop(),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.grey900,
                padding: AppSpacing.only(
                  left: AppSpacing.s12,
                  right: AppSpacing.xs,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FigmaAsset('login/imgVuesaxLinearArrowLeft', size: 16),
                  AppSpacing.gapW8,
                  Flexible(
                    child: Text(
                      context.tr('common.actions.back'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: designText(
                        AppTextSizes.sm,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final padding = AppSpacing.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.xl,
                      AppSpacing.md,
                      math.max(
                        register ? AppSpacing.xl : AppSpacing.xxl,
                        MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
                      ),
                    );
                    return SingleChildScrollView(
                      padding: padding,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(
                            0,
                            bounds.maxHeight - padding.vertical,
                          ),
                        ),
                        child: IntrinsicHeight(
                          child: Form(
                            key: form,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  context.tr(
                                    register
                                        ? 'auth.email.registerHeadline'
                                        : 'auth.email.loginHeadline',
                                  ),
                                  style: designHeading(32, height: 1),
                                ),
                                AppSpacing.gapH32,
                                if (register) ...[
                                  CustomAppTextField(
                                    key: const Key('name'),
                                    label: context.tr('auth.email.nameLabel'),
                                    hintText: context.tr('auth.email.nameHint'),
                                    controller: name,
                                    validator: requiredName,
                                    enabled: !busy,
                                  ),
                                  AppSpacing.gapH12,
                                ],
                                CustomAppTextField(
                                  key: const Key('email'),
                                  label: context.tr('auth.email.emailLabel'),
                                  hintText: '@email.com',
                                  controller: email,
                                  keyboardType: TextInputType.emailAddress,
                                  validator: validEmail,
                                  enabled: !busy,
                                ),
                                AppSpacing.gapH12,
                                CustomAppTextField(
                                  key: const Key('password'),
                                  label: context.tr('auth.email.passwordLabel'),
                                  hintText: context.tr(
                                    'auth.email.passwordHint',
                                  ),
                                  controller: password,
                                  isPassword: true,
                                  enabled: !busy,
                                  validator: register
                                      ? validPassword
                                      : (value) =>
                                            value == null || value.isEmpty
                                            ? context.tr(
                                                'auth.email.passwordRequired',
                                              )
                                            : null,
                                ),
                                if (register) ...[
                                  AppSpacing.gapH12,
                                  CustomAppTextField(
                                    key: const Key('confirmPassword'),
                                    label: context.tr(
                                      'auth.email.confirmPasswordLabel',
                                    ),
                                    hintText: context.tr(
                                      'auth.email.passwordHint',
                                    ),
                                    controller: confirmation,
                                    isPassword: true,
                                    enabled: !busy,
                                    validator: (value) =>
                                        value != password.text ||
                                            value == null ||
                                            value.isEmpty
                                        ? context.tr(
                                            'auth.email.confirmPasswordMismatch',
                                          )
                                        : null,
                                  ),
                                ] else
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton(
                                      style: TextButton.styleFrom(
                                        padding: AppSpacing.zero,
                                      ),
                                      onPressed: busy ? null : resetPassword,
                                      child: Text(
                                        context.tr('auth.email.forgotPassword'),
                                        style: designText(
                                          AppTextSizes.sm,
                                          weight: FontWeight.w500,
                                          color: AppColors.primary600,
                                        ),
                                      ),
                                    ),
                                  ),
                                if (error != null)
                                  Padding(
                                    padding: AppSpacing.top12,
                                    child: ErrorNotice(error!),
                                  ),
                                AppSpacing.gapH24,
                                const Spacer(),
                                CustomAppButton(
                                  key: const Key('authSubmit'),
                                  text: context.tr(
                                    register
                                        ? 'auth.email.registerTitle'
                                        : 'auth.email.loginTitle',
                                  ),
                                  onPressed: submit,
                                  isLoading: busy,
                                ),
                                AppSpacing.gapH16,
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Divider(color: AppColors.grey100),
                                    ),
                                    Padding(
                                      padding: AppSpacing.horizontal10,
                                      child: Text(
                                        context.tr('auth.email.orDivider'),
                                        style: designText(AppTextSizes.base),
                                      ),
                                    ),
                                    const Expanded(
                                      child: Divider(color: AppColors.grey100),
                                    ),
                                  ],
                                ),
                                AppSpacing.gapH16,
                                CustomAppButton(
                                  key: const Key('authSwitch'),
                                  text: context.tr(
                                    register
                                        ? 'auth.email.switchToLogin'
                                        : 'auth.email.switchToRegister',
                                  ),
                                  isSecondary: true,
                                  onPressed: busy
                                      ? null
                                      : () => switchMode(!register),
                                ),
                                if (register) ...[
                                  AppSpacing.gapH16,
                                  const TermsCaption(),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
