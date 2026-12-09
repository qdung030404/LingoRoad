import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/l10n/app_localizations.dart';
import '../core/l10n/l10n_keys.dart';
import '../core/theme/app_borders.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_radius.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import 'figma_widgets.dart';

String formatVietnamHistoryDate(String? value, {bool compact = false}) {
  final utc = DateTime.tryParse(value ?? '')?.toUtc();
  if (utc == null) return '';
  final vn = utc.add(const Duration(hours: 7));
  String two(int v) => v.toString().padLeft(2, '0');
  final day = '${two(vn.day)}/${two(vn.month)}';
  final time = '${two(vn.hour)}:${two(vn.minute)}';
  return compact ? '$day · $time' : '$day/${vn.year}, $time';
}

TextStyle historyHeading(double size) =>
    designHeading(size).copyWith(fontWeight: FontWeight.w500);

TextStyle historyText(
  double size, {
  Color color = AppColors.grey900,
  FontWeight weight = FontWeight.w400,
}) => designText(size, color: color, weight: weight);

ButtonStyle historyButtonStyle(Color color) => FilledButton.styleFrom(
  minimumSize: const Size(0, 48),
  padding: AppSpacing.listTileSmPadding,
  backgroundColor: color,
  foregroundColor: AppColors.grey0,
  textStyle: historyText(AppTextSizes.xl, weight: FontWeight.w500),
);

class _HistoryConfirmSheet extends StatelessWidget {
  const _HistoryConfirmSheet({
    required this.count,
    required this.preview,
    required this.retentionMessage,
    required this.itemLabel,
    required this.destinationLabel,
  });

  final int count;
  final List<({String title, String date})> preview;
  final String retentionMessage;
  final String itemLabel;
  final String destinationLabel;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: AppSpacing.fromLTRB(AppSpacing.sm, 0, AppSpacing.sm, AppSpacing.sm),
    child: Material(
      color: AppColors.grey0,
      borderRadius: AppRadius.dialogRadius,
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        padding: AppSpacing.fromLTRB(
          AppSpacing.md,
          AppSpacing.s18,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.error0,
                  borderRadius: AppRadius.cardSm,
                ),
                child: const HistoryIcon(HistoryIcon.trash),
              ),
            ),
            AppSpacing.gapH8,
            Semantics(
              header: true,
              child: Text(
                context.tr(
                  L10nKeys.commonHistoryConfirmDeleteTitle,
                  args: <String, Object?>{
                    'count': count,
                    'itemLabel': itemLabel,
                    'destinationLabel': destinationLabel,
                  },
                ),
                style: historyHeading(AppTextSizes.display),
              ),
            ),
            AppSpacing.gapH8,
            Text(
              retentionMessage,
              style: historyText(AppTextSizes.base, color: AppColors.grey800),
            ),
            AppSpacing.gapH16,
            Container(
              padding: AppSpacing.tileTallPadding,
              decoration: const BoxDecoration(
                color: AppColors.grey25,
                borderRadius: AppRadius.cardSm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, item) in preview.indexed)
                    Padding(
                      padding: index == 0
                          ? AppSpacing.zero
                          : AppSpacing.only(top: AppSpacing.s9),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              style: historyText(
                                AppTextSizes.base,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                          AppSpacing.gapW8,
                          Text(
                            item.date,
                            style: historyText(
                              AppTextSizes.sm,
                              color: AppColors.grey800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (count > preview.length)
                    Padding(
                      padding: AppSpacing.only(top: AppSpacing.s9),
                      child: Text(
                        context.tr(
                          L10nKeys.commonHistoryMoreItems,
                          args: <String, Object?>{
                            'count': count - preview.length,
                            'itemLabel': itemLabel,
                          },
                        ),
                        style: historyText(
                          AppTextSizes.sm,
                          color: AppColors.grey800,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            AppSpacing.gapH16,
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: AppSpacing.tilePadding,
                      foregroundColor: AppColors.grey900,
                      side: AppBorders.subtleSide,
                      textStyle: historyText(
                        AppTextSizes.xl,
                        weight: FontWeight.w500,
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(context.tr(L10nKeys.commonActionsCancel)),
                  ),
                ),
                AppSpacing.gapW10,
                Expanded(
                  child: FilledButton(
                    style: historyButtonStyle(AppColors.error200),
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(
                      context.tr(
                        L10nKeys.commonHistoryDeleteCount,
                        args: <String, Object?>{
                          'count': count,
                          'itemLabel': itemLabel,
                        },
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class HistoryIcon extends StatelessWidget {
  const HistoryIcon(this.paths, {super.key, this.color});

  static const back =
      '<path d="m14.75 5.5-5.7 5.7a1.13 1.13 0 0 0 0 1.6l5.7 5.7"/>';
  static const next = '<path d="m10 7 4.45 4.45a.78.78 0 0 1 0 1.1L10 17"/>';
  static const close = '<path d="m7 7 10 10m0-10L7 17"/>';
  static const trash =
      '<path d="M5 7.5h14M9 7.5V6.3a1.6 1.6 0 0 1 1.6-1.6h2.8'
      'A1.6 1.6 0 0 1 15 6.3v1.2M6.7 7.5l.65 9.57a2 2 0 0 0 2 1.87h5.3'
      'a2 2 0 0 0 2-1.87l.65-9.57M10.3 10.8v4.9m3.4-4.9v4.9"/>';

  final String paths;
  final Color? color;

  static const int _maxCachedLoaders = 64;
  static final Map<String, SvgStringLoader> _loaderCache =
      <String, SvgStringLoader>{};

  static SvgStringLoader _loaderFor(String paths) {
    final existing = _loaderCache.remove(paths);
    if (existing != null) {
      _loaderCache[paths] = existing;
      return existing;
    }
    if (_loaderCache.length >= _maxCachedLoaders) {
      _loaderCache.remove(_loaderCache.keys.first);
    }
    final created = SvgStringLoader(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
      'stroke="black" stroke-width="1.85" stroke-linecap="round" stroke-linejoin="round">'
      '$paths</svg>',
    );
    _loaderCache[paths] = created;
    return created;
  }

  @override
  Widget build(BuildContext context) => SvgPicture(
    _loaderFor(paths),
    width: 24,
    height: 24,
    colorFilter: ColorFilter.mode(
      color ?? IconTheme.of(context).color ?? AppColors.grey900,
      BlendMode.srcIn,
    ),
  );
}

class HistorySelectionAction extends StatelessWidget {
  const HistorySelectionAction({
    super.key,
    required this.selecting,
    required this.onPressed,
    this.itemLabel,
  });

  final bool selecting;
  final VoidCallback? onPressed;
  final String? itemLabel;

  @override
  Widget build(BuildContext context) {
    final resolvedItemLabel =
        itemLabel ?? context.tr(L10nKeys.commonHistoryDefaultItemLabel);
    return Center(
      child: IconButton(
        tooltip: selecting
            ? context.tr(L10nKeys.commonHistoryExitSelection)
            : context.tr(
                L10nKeys.commonHistorySelectToDelete,
                args: <String, Object?>{'itemLabel': resolvedItemLabel},
              ),
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: Size.square(selecting ? 44 : 48),
        tapTargetSize: MaterialTapTargetSize.padded,
        backgroundColor: selecting ? AppColors.error0 : AppColors.grey0,
        foregroundColor: selecting ? AppColors.error300 : AppColors.grey900,
        side: AppBorders.side(
          selecting ? AppColors.error25 : AppColors.grey100,
        ),
      ),
      icon: HistoryIcon(selecting ? HistoryIcon.close : HistoryIcon.trash),
    ),
  );
  }
}

class HistorySelectionMark extends StatelessWidget {
  const HistorySelectionMark({
    super.key,
    required this.title,
    required this.selected,
    this.onTap,
    this.itemLabel,
  });

  final String title;
  final bool selected;
  final VoidCallback? onTap;
  final String? itemLabel;

  @override
  Widget build(BuildContext context) {
    final resolvedItemLabel =
        itemLabel ?? context.tr(L10nKeys.commonHistoryDefaultItemLabel);
    return Semantics(
      container: true,
      label: context.tr(
        L10nKeys.commonHistorySelectItemLabel,
        args: <String, Object?>{
          'itemLabel': resolvedItemLabel,
          'title': title,
        },
      ),
    checked: selected,
    enabled: onTap != null,
    onTap: onTap,
    child: selected
        ? const FigmaAsset('review/imgVuesaxLinearTickCircle')
        : Icon(
            Icons.radio_button_unchecked,
            size: 22,
            color: onTap != null ? AppColors.grey700 : AppColors.grey400,
          ),
    );
  }
}

class HistorySelectionBar extends StatelessWidget {
  const HistorySelectionBar({
    super.key,
    required this.count,
    required this.saving,
    required this.duration,
    required this.onDelete,
    this.itemLabel,
  });

  final int count;
  final bool saving;
  final Duration duration;
  final VoidCallback onDelete;
  final String? itemLabel;

  @override
  Widget build(BuildContext context) {
    final resolvedItemLabel =
        itemLabel ?? context.tr(L10nKeys.commonHistoryDefaultItemLabel);
    return TweenAnimationBuilder<double>(
    duration: duration,
    curve: Curves.easeOutCubic,
    tween: Tween(begin: 0, end: 1),
    builder: (context, value, child) => Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, 8 * (1 - value)),
        child: child,
      ),
    ),
    child: Container(
      margin: AppSpacing.symmetric(horizontal: AppSpacing.xs),
      padding: AppSpacing.fromLTRB(
        AppSpacing.md,
        AppSpacing.s9,
        AppSpacing.s10,
        AppSpacing.s9,
      ),
      decoration: const BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.lgRadius,
        border: AppBorders.subtle,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                count == 0
                    ? context.tr(
                        L10nKeys.commonHistoryNoneSelected,
                        args: <String, Object?>{
                          'itemLabel': resolvedItemLabel,
                        },
                      )
                    : context.tr(
                        L10nKeys.commonHistorySelectedCount,
                        args: <String, Object?>{
                          'count': count,
                          'itemLabel': resolvedItemLabel,
                        },
                      ),
                style: historyText(
                  AppTextSizes.base,
                  color: count == 0 ? AppColors.grey800 : AppColors.grey900,
                  weight: FontWeight.w600,
                ),
              ),
            ),
          ),
          AppSpacing.gapW12,
          FilledButton(
            style: historyButtonStyle(
              AppColors.grey900,
            ).copyWith(minimumSize: const WidgetStatePropertyAll(Size(96, 48))),
            onPressed: saving || count == 0 ? null : onDelete,
            child: saving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(context.tr(L10nKeys.commonActionsDelete)),
          ),
        ],
      ),
    ),
    );
  }
}

Future<bool?> confirmHistoryHide(
  BuildContext context, {
  required int count,
  required List<({String title, String date})> preview,
  String? retentionMessage,
  String? itemLabel,
  String? destinationLabel,
}) {
  final l10n = context.l10n;
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.transparent,
    barrierColor: AppColors.grey900.withValues(alpha: .36),
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 220),
            reverseDuration: Duration(milliseconds: 180),
          ),
    builder: (context) => _HistoryConfirmSheet(
      count: count,
      preview: preview,
      retentionMessage:
          retentionMessage ?? l10n.tr(L10nKeys.commonHistoryDefaultRetention),
      itemLabel: itemLabel ?? l10n.tr(L10nKeys.commonHistoryDefaultItemLabel),
      destinationLabel:
          destinationLabel ??
          l10n.tr(L10nKeys.commonHistoryDefaultDestinationLabel),
    ),
  );
}

SnackBar historyHiddenMessage(
  int count, {
  String? itemLabel,
  String? destinationLabel,
  AppLocalizations? l10n,
}) {
  final resolved = l10n ?? AppLocalizations.current;
  return SnackBar(
    content: Text(
      resolved.tr(
        L10nKeys.commonHistoryDeletedMessage,
        args: <String, Object?>{
          'count': count,
          'itemLabel':
              itemLabel ?? resolved.tr(L10nKeys.commonHistoryDefaultItemLabel),
          'destinationLabel':
              destinationLabel ??
              resolved.tr(L10nKeys.commonHistoryDefaultDestinationLabel),
        },
      ),
      style: historyText(AppTextSizes.base, color: AppColors.grey0),
    ),
  backgroundColor: AppColors.primary900,
  behavior: SnackBarBehavior.floating,
  margin: AppSpacing.fromLTRB(
    AppSpacing.md,
    0,
    AppSpacing.md,
    AppSpacing.s12,
  ),
  shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
);
}
