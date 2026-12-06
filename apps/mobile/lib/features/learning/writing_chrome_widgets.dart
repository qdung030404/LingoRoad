import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_media_image.dart';
import 'preview_model.dart';
import 'writing_evaluation_service.dart';

const Cubic _kWritingSpringCurve = Cubic(0.22, 1.0, 0.36, 1.0);

String _twoDigits(int value) => value.toString().padLeft(2, '0');

/// Định dạng thời điểm nộp bài hiển thị trong Bottom Sheet lịch sử theo chủ đề.
String formatWritingSubmissionTime(DateTime time) {
  if (time.millisecondsSinceEpoch <= 0) {
    return 'Lần nộp trước';
  }
  final local = time.toLocal();
  final now = DateTime.now();
  final diff = now.difference(local);
  if (!diff.isNegative && diff.inMinutes < 2) {
    return 'Vừa xong';
  }
  final hhmm = '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
  final today = DateTime(now.year, now.month, now.day);
  final targetDay = DateTime(local.year, local.month, local.day);
  final dayDiff = today.difference(targetDay).inDays;
  if (dayDiff == 0) {
    return 'Hôm nay, $hhmm';
  }
  if (dayDiff == 1) {
    return 'Hôm qua, $hhmm';
  }
  return '${_twoDigits(local.day)}/${_twoDigits(local.month)}/${local.year}, $hhmm';
}

/// Khung màn hình chung cho Luyện viết & Kết quả đánh giá AI theo Phương án A:
/// ảnh bìa full-bleed hòa tan gradient xanh ngọc, thanh điều hướng kính mờ tự
/// đổi màu khi cuộn quá 68px và nút mở lịch sử bài đã viết của chủ đề hiện tại.
class WritingHeroScaffold extends StatefulWidget {
  const WritingHeroScaffold({
    super.key,
    required this.scrollController,
    required this.topBarTitle,
    required this.scrolledTitle,
    required this.coverImageUrl,
    required this.heroPills,
    required this.heroTitle,
    required this.bodyChildren,
    this.bottomBar,
    this.onBack,
    this.onOpenHistory,
    this.historyCount = 0,
    this.compactHero = false,
    this.heroImageKey,
  });

  final ScrollController scrollController;
  final String topBarTitle;
  final String scrolledTitle;
  final String coverImageUrl;
  final List<String> heroPills;
  final String heroTitle;
  final List<Widget> bodyChildren;
  final Widget? bottomBar;
  final VoidCallback? onBack;
  final VoidCallback? onOpenHistory;
  final int historyCount;
  final bool compactHero;
  final Key? heroImageKey;

  @override
  State<WritingHeroScaffold> createState() => _WritingHeroScaffoldState();
}

class _WritingHeroScaffoldState extends State<WritingHeroScaffold> {
  static const double _scrollThreshold = 68.0;
  static const double _navBarHeight = 52.0;
  static const double _dissolveHeight = 116.0;

  final ValueNotifier<double> _scrollOffset = ValueNotifier<double>(0.0);
  bool _isScrolled = false;

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_handleScroll);
    _syncScrollMetrics(notifyState: false);
  }

  @override
  void didUpdateWidget(covariant WritingHeroScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController.removeListener(_handleScroll);
      widget.scrollController.addListener(_handleScroll);
      _syncScrollMetrics(notifyState: true);
    }
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_handleScroll);
    _scrollOffset.dispose();
    super.dispose();
  }

  void _handleScroll() {
    _syncScrollMetrics(notifyState: true);
  }

  void _syncScrollMetrics({required bool notifyState}) {
    final controller = widget.scrollController;
    final rawOffset = controller.positions.length == 1
        ? controller.offset
        : 0.0;
    final clamped = math.max(0.0, rawOffset);
    if ((_scrollOffset.value - clamped).abs() > 0.25) {
      _scrollOffset.value = clamped;
    }
    final nextScrolled = clamped > _scrollThreshold;
    if (nextScrolled != _isScrolled) {
      if (notifyState && mounted) {
        setState(() => _isScrolled = nextScrolled);
      } else {
        _isScrolled = nextScrolled;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final media = MediaQuery.of(context);
    final topInset = media.padding.top;
    final bottomInset = media.padding.bottom;
    final isNarrow = media.size.width < 355;
    final horizontalPadding = isNarrow ? 12.0 : 16.0;

    final photoHeight =
        topInset +
        _navBarHeight +
        (widget.compactHero
            ? (isNarrow ? 132.0 : 144.0)
            : (isNarrow ? 140.0 : 152.0));
    final heroTopPadding =
        topInset +
        _navBarHeight +
        (widget.compactHero
            ? (isNarrow ? 20.0 : 26.0)
            : (isNarrow ? 30.0 : 40.0));
    final backdropTotalHeight = photoHeight + _dissolveHeight - 1;

    final overlayStyle =
        (_isScrolled ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: AppColors.grey25,
              systemNavigationBarIconBrightness: Brightness.dark,
            );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        backgroundColor: AppColors.grey25,
        body: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  SingleChildScrollView(
                    controller: widget.scrollController,
                    child: Stack(
                      children: [
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: backdropTotalHeight,
                          child: _WritingCoverHeroBackdrop(
                            imageKey: widget.heroImageKey,
                            coverImageUrl: widget.coverImageUrl,
                            semanticLabel: widget.heroTitle,
                            photoHeight: photoHeight,
                            dissolveHeight: _dissolveHeight,
                            scrollOffset: _scrollOffset,
                            disableAnimations: disableAnimations,
                          ),
                        ),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: backdropTotalHeight,
                          ),
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 560),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(height: heroTopPadding),
                                  Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      isNarrow ? 14 : 20,
                                      0,
                                      isNarrow ? 14 : 20,
                                      14,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        if (widget.heroPills.isNotEmpty) ...[
                                          Wrap(
                                            alignment: WrapAlignment.center,
                                            spacing: 6,
                                            runSpacing: 6,
                                            children: [
                                              for (final pill
                                                  in widget.heroPills)
                                                if (pill.trim().isNotEmpty)
                                                  _HeroGlassPill(
                                                    label: pill.trim(),
                                                  ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                        ],
                                        ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 340,
                                          ),
                                          child: Text(
                                            widget.heroTitle,
                                            textAlign: TextAlign.center,
                                            style:
                                                designHeading(
                                                  isNarrow ? 19.5 : 22,
                                                  color: Colors.white,
                                                  height: 1.28,
                                                ).copyWith(
                                                  fontWeight: FontWeight.w700,
                                                  shadows: const [
                                                    Shadow(
                                                      color: Color(0x6B091A10),
                                                      blurRadius: 12,
                                                      offset: Offset(0, 2),
                                                    ),
                                                  ],
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      horizontalPadding,
                                      2,
                                      horizontalPadding,
                                      widget.bottomBar == null
                                          ? math.max(20.0, bottomInset + 16)
                                          : 20,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: widget.bodyChildren,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: PracticeOverlayTopBar(
                      scrolled: _isScrolled,
                      topBarTitle: widget.topBarTitle,
                      scrolledTitle: widget.scrolledTitle,
                      onBack: widget.onBack,
                      onOpenHistory: widget.onOpenHistory,
                      historyCount: widget.historyCount,
                      disableAnimations: disableAnimations,
                    ),
                  ),
                ],
              ),
            ),
            if (widget.bottomBar != null)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.grey25.withValues(alpha: 0.96),
                  border: const Border(
                    top: BorderSide(color: AppColors.grey100),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          10,
                          horizontalPadding,
                          12,
                        ),
                        child: widget.bottomBar!,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WritingCoverHeroBackdrop extends StatelessWidget {
  const _WritingCoverHeroBackdrop({
    required this.imageKey,
    required this.coverImageUrl,
    required this.semanticLabel,
    required this.photoHeight,
    required this.dissolveHeight,
    required this.scrollOffset,
    required this.disableAnimations,
  });

  final Key? imageKey;
  final String coverImageUrl;
  final String semanticLabel;
  final double photoHeight;
  final double dissolveHeight;
  final ValueNotifier<double> scrollOffset;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    final image = LearningMediaImage(
      key: imageKey,
      imageUrl: coverImageUrl,
      width: double.infinity,
      height: photoHeight,
      fit: BoxFit.cover,
      semanticLabel: semanticLabel,
      backgroundColor: const Color(0xFF1B3F26),
    );

    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: photoHeight,
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (disableAnimations)
                    image
                  else
                    ValueListenableBuilder<double>(
                      valueListenable: scrollOffset,
                      builder: (context, offset, child) {
                        final parallax = math.min(48.0, offset * 0.24);
                        return Transform.translate(
                          offset: Offset(0, parallax),
                          child: Transform.scale(scale: 1.04, child: child),
                        );
                      },
                      child: image,
                    ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x7A0C2215),
                          Color(0x0A0C2215),
                          Color(0x3D133620),
                          Color(0xBD1B4B2E),
                          Color(0xF2215937),
                          Color(0xFF245E3A),
                        ],
                        stops: [0.0, 0.24, 0.48, 0.70, 0.88, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: photoHeight - 1,
            left: 0,
            right: 0,
            height: dissolveHeight,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF245E3A),
                    Color(0xFF337A4B),
                    Color(0xFF53A46B),
                    Color(0xFF8CC89E),
                    Color(0xFFC7E6D1),
                    Color(0xFFE7F3ED),
                    AppColors.grey25,
                  ],
                  stops: [0.0, 0.20, 0.40, 0.58, 0.75, 0.89, 1.0],
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.52, -0.72),
                  radius: 0.75,
                  colors: [Color(0x3DA6F0C0), Color(0x00A6F0C0)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroGlassPill extends StatelessWidget {
  const _HeroGlassPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0x33FFFFFF),
        borderRadius: AppRadius.pill,
        border: Border.all(color: const Color(0x5CFFFFFF)),
      ),
      child: Text(
        label,
        style: designText(
          12,
          weight: FontWeight.w700,
          color: Colors.white,
          height: 1.25,
        ),
      ),
    );
  }
}

class PracticeOverlayTopBar extends StatelessWidget {
  const PracticeOverlayTopBar({
    super.key,
    required this.scrolled,
    required this.topBarTitle,
    required this.scrolledTitle,
    this.onBack,
    this.onOpenHistory,
    this.historyCount = 0,
    this.disableAnimations = false,
    this.historyButtonKey = const Key('writingTopicHistoryButton'),
    this.historyTooltip = 'Bài đã viết chủ đề này',
  });

  final bool scrolled;
  final String topBarTitle;
  final String scrolledTitle;
  final VoidCallback? onBack;
  final VoidCallback? onOpenHistory;
  final int historyCount;
  final bool disableAnimations;
  final Key historyButtonKey;
  final String historyTooltip;

  @override
  Widget build(BuildContext context) {
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return AnimatedContainer(
      key: const ValueKey('writingOverlayTopBarSurface'),
      duration: duration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: scrolled ? AppColors.grey0 : Colors.transparent,
        borderRadius: scrolled
            ? const BorderRadius.vertical(bottom: Radius.circular(16))
            : BorderRadius.zero,
        border: Border.all(
          color: scrolled ? AppColors.grey100 : Colors.transparent,
        ),
        boxShadow: scrolled
            ? const [
                BoxShadow(
                  color: Color(0x0F132C1C),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ]
            : const [],
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 48,
                  height: 48,
                  child: onBack == null
                      ? null
                      : IconButton(
                          tooltip: 'Quay lại',
                          padding: EdgeInsets.zero,
                          onPressed: onBack,
                          icon: AnimatedContainer(
                            duration: duration,
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: scrolled
                                  ? AppColors.grey50
                                  : const Color(0x33FFFFFF),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: scrolled
                                    ? AppColors.grey100
                                    : const Color(0x5CFFFFFF),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.chevron_left_rounded,
                              color: scrolled
                                  ? AppColors.grey900
                                  : Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: duration,
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) =>
                        FadeTransition(opacity: animation, child: child),
                    child: scrolled
                        ? Text(
                            scrolledTitle,
                            key: const ValueKey('writing-nav-title-scrolled'),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designHeading(
                              15.5,
                              color: AppColors.grey900,
                              height: 1.2,
                            ).copyWith(fontWeight: FontWeight.w700),
                          )
                        : Text(
                            topBarTitle,
                            key: const ValueKey('writing-nav-title-primary'),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                designHeading(
                                  17.5,
                                  color: Colors.white,
                                  height: 1.2,
                                ).copyWith(
                                  fontWeight: FontWeight.w700,
                                  shadows: const [
                                    Shadow(
                                      color: Color(0x52091A10),
                                      blurRadius: 6,
                                      offset: Offset(0, 1),
                                    ),
                                  ],
                                ),
                          ),
                  ),
                ),
                if (onOpenHistory != null)
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: IconButton(
                      key: historyButtonKey,
                      tooltip: historyTooltip,
                      padding: EdgeInsets.zero,
                      onPressed: onOpenHistory,
                      icon: SizedBox(
                        width: 44,
                        height: 44,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            AnimatedContainer(
                              duration: duration,
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: scrolled
                                    ? AppColors.primary25
                                    : const Color(0x33FFFFFF),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: scrolled
                                      ? AppColors.primary100
                                      : const Color(0x5CFFFFFF),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.history_rounded,
                                color: scrolled
                                    ? AppColors.primary700
                                    : Colors.white,
                                size: 20,
                              ),
                            ),
                            if (historyCount > 0)
                              Positioned(
                                top: 0,
                                right: 0,
                                child: _BumpBadge(
                                  key: const Key('writingTopicHistoryBadge'),
                                  text: '$historyCount',
                                  backgroundColor: AppColors.primary500,
                                  textColor: AppColors.grey0,
                                  borderColor: AppColors.grey0,
                                  borderWidth: 1.5,
                                  fontSize: 10.5,
                                  horizontalPadding: 5,
                                  verticalPadding: 0,
                                  minWidth: 18,
                                  height: 18,
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x470F2A18),
                                      blurRadius: 6,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 48, height: 48),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WritingSegmentTab {
  const WritingSegmentTab({
    required this.key,
    required this.label,
    this.icon,
    this.badgeText,
    this.badgeKey,
  });

  final Key key;
  final String label;
  final IconData? icon;
  final String? badgeText;
  final Key? badgeKey;
}

/// Thanh chuyển tab dạng viên thuốc trượt mượt theo Phương án A.
class WritingSlidingSegmentedControl extends StatelessWidget {
  const WritingSlidingSegmentedControl({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
    this.compact = false,
  });

  final List<WritingSegmentTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (tabs.isEmpty) return const SizedBox.shrink();

    final count = tabs.length;
    final safeIndex = selectedIndex.clamp(0, count - 1);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 260);
    final outerRadius = compact ? BorderRadius.circular(10) : AppRadius.pill;
    final innerRadius = compact ? BorderRadius.circular(8) : AppRadius.pill;
    final trackPadding = compact ? 3.0 : 4.0;

    return Container(
      padding: EdgeInsets.all(trackPadding),
      decoration: BoxDecoration(
        color: compact ? AppColors.grey50 : const Color(0xF0E8EEF4),
        borderRadius: outerRadius,
        border: compact
            ? null
            : Border.all(color: AppColors.grey0.withValues(alpha: 0.85)),
        boxShadow: compact
            ? null
            : const [
                BoxShadow(
                  color: Color(0x14132C1C),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth;
          final tabWidth = maxWidth / count;
          final isNarrow = maxWidth < 330;

          return Stack(
            children: [
              AnimatedPositioned(
                duration: duration,
                curve: _kWritingSpringCurve,
                top: 0,
                bottom: 0,
                left: tabWidth * safeIndex,
                width: tabWidth,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.grey0,
                      borderRadius: innerRadius,
                      border: compact
                          ? null
                          : Border.all(color: const Color(0xFFE4EBE6)),
                      boxShadow: [
                        BoxShadow(
                          color: compact
                              ? const Color(0x171A2029)
                              : const Color(0x1A183020),
                          blurRadius: compact ? 5 : 8,
                          offset: Offset(0, compact ? 1 : 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < count; i++)
                    Expanded(
                      child: _buildTabButton(
                        tab: tabs[i],
                        selected: i == safeIndex,
                        isNarrow: isNarrow,
                        radius: innerRadius,
                        onTap: () => onSelected(i),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTabButton({
    required WritingSegmentTab tab,
    required bool selected,
    required bool isNarrow,
    required BorderRadius radius,
    required VoidCallback onTap,
  }) {
    final hasBadge = tab.badgeText != null && tab.badgeText!.trim().isNotEmpty;
    final showIcon = tab.icon != null && !(isNarrow && hasBadge);
    final labelColor = selected
        ? (compact ? AppColors.grey900 : AppColors.primary800)
        : AppColors.grey800;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: tab.key,
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: compact ? 38 : 40),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isNarrow ? 4 : 8,
                vertical: 6,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showIcon) ...[
                    Icon(tab.icon, size: isNarrow ? 14 : 16, color: labelColor),
                    SizedBox(width: isNarrow ? 4 : 6),
                  ],
                  Flexible(
                    child: Text(
                      tab.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: designText(
                        isNarrow ? 12 : (compact ? 13 : 13.5),
                        weight: FontWeight.w600,
                        color: labelColor,
                        height: 1.25,
                      ),
                    ),
                  ),
                  if (hasBadge) ...[
                    SizedBox(width: isNarrow ? 4 : 6),
                    _BumpBadge(
                      key: tab.badgeKey,
                      text: tab.badgeText!.trim(),
                      backgroundColor: selected
                          ? AppColors.primary25
                          : const Color(0x121A2029),
                      textColor: selected
                          ? AppColors.primary700
                          : AppColors.grey800,
                      fontSize: isNarrow ? 10.5 : 11.5,
                      horizontalPadding: isNarrow ? 5 : 6,
                      verticalPadding: 1.5,
                      minWidth: isNarrow ? 18 : 22,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BumpBadge extends StatefulWidget {
  const _BumpBadge({
    super.key,
    required this.text,
    required this.backgroundColor,
    required this.textColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.fontSize = 11.5,
    this.horizontalPadding = 6.0,
    this.verticalPadding = 1.5,
    this.minWidth = 20.0,
    this.height,
    this.boxShadow,
  });

  final String text;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;
  final double borderWidth;
  final double fontSize;
  final double horizontalPadding;
  final double verticalPadding;
  final double minWidth;
  final double? height;
  final List<BoxShadow>? boxShadow;

  @override
  State<_BumpBadge> createState() => _BumpBadgeState();
}

class _BumpBadgeState extends State<_BumpBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.2,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 45,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.2,
        end: 1.0,
      ).chain(CurveTween(curve: _kWritingSpringCurve)),
      weight: 55,
    ),
  ]).animate(_controller);

  bool _disableAnimations = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(covariant _BumpBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text && !_disableAnimations) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        constraints: BoxConstraints(
          minWidth: widget.minWidth,
          minHeight: widget.height ?? 0,
        ),
        height: widget.height,
        padding: EdgeInsets.symmetric(
          horizontal: widget.horizontalPadding,
          vertical: widget.verticalPadding,
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: AppRadius.pill,
          border: widget.borderColor == null
              ? null
              : Border.all(
                  color: widget.borderColor!,
                  width: widget.borderWidth,
                ),
          boxShadow: widget.boxShadow,
        ),
        child: Text(
          widget.text,
          maxLines: 1,
          style: designText(
            widget.fontSize,
            weight: FontWeight.w700,
            color: widget.textColor,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}

/// Chuyển nội dung tab bằng hiệu ứng trượt ngang nhẹ theo hướng chuyển tab + fade.
class WritingDirectionalTabSwitcher extends StatefulWidget {
  const WritingDirectionalTabSwitcher({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<WritingDirectionalTabSwitcher> createState() =>
      _WritingDirectionalTabSwitcherState();
}

class _WritingDirectionalTabSwitcherState
    extends State<WritingDirectionalTabSwitcher> {
  int _direction = 1;

  @override
  void didUpdateWidget(covariant WritingDirectionalTabSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _direction = widget.index > oldWidget.index ? 1 : -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final keyedChild = widget.child.key != null
        ? widget.child
        : KeyedSubtree(key: ValueKey<int>(widget.index), child: widget.child);
    final activeKey = keyedChild.key;

    return AnimatedSwitcher(
      duration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 240),
      reverseDuration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 160),
      switchInCurve: _kWritingSpringCurve,
      switchOutCurve: Curves.easeOut,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.topCenter,
        children: [...previousChildren, ?currentChild],
      ),
      transitionBuilder: (child, animation) {
        if (disableAnimations) return child;
        final isIncoming = child.key == activeKey;
        final offsetTween = Tween<Offset>(
          begin: Offset(isIncoming ? _direction * 0.04 : -_direction * 0.04, 0),
          end: Offset.zero,
        );
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: offsetTween.animate(animation),
            child: child,
          ),
        );
      },
      child: keyedChild,
    );
  }
}

enum WritingGrammarCardTone { target, mastered, warning, neutral }

/// Thẻ công thức ngữ pháp 1 lớp chuẩn bản mẫu, tách phần tên tiếng Việt và
/// công thức tiếng Anh hỗ trợ tra từ ngữ cảnh.
class WritingGrammarFormulaCard extends StatelessWidget {
  const WritingGrammarFormulaCard({
    super.key,
    required this.rawGrammarPoint,
    this.indexNumber,
    this.statusPill,
    this.evidenceSentence,
    this.feedbackVi,
    this.tone = WritingGrammarCardTone.target,
  });

  final String rawGrammarPoint;
  final int? indexNumber;
  final Widget? statusPill;
  final String? evidenceSentence;
  final String? feedbackVi;
  final WritingGrammarCardTone tone;

  (Color bg, Color border, Color titleColor, Color accentBar) _palette() {
    switch (tone) {
      case WritingGrammarCardTone.target:
      case WritingGrammarCardTone.mastered:
        return (
          const Color(0xFFFAFDFB),
          const Color(0xFFCFE9D8),
          AppColors.primary800,
          AppColors.primary500,
        );
      case WritingGrammarCardTone.warning:
        return (
          const Color(0xFFFFFDF8),
          const Color(0xFFF5DEC0),
          const Color(0xFF9A5500),
          AppColors.warning200,
        );
      case WritingGrammarCardTone.neutral:
        return (
          const Color(0xFFF9FBFD),
          AppColors.grey100,
          AppColors.grey900,
          AppColors.grey300,
        );
    }
  }

  Widget _buildIndexBadge(int index) {
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primary50,
        borderRadius: AppRadius.xsRadius,
      ),
      child: Text(
        '$index',
        style: designText(
          12.5,
          weight: FontWeight.w800,
          color: AppColors.primary800,
          height: 1.1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (title, formula) = splitWritingGrammarPoint(rawGrammarPoint);
    final (bg, border, titleColor, accentBar) = _palette();
    final evidence = evidenceSentence?.trim() ?? '';
    final feedback = feedbackVi?.trim() ?? '';
    final titleStyle = designText(
      14,
      weight: FontWeight.w700,
      color: titleColor,
      height: 1.38,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (statusPill == null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (indexNumber != null) ...[
                  _buildIndexBadge(indexNumber!),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: indexNumber != null ? 1 : 0),
                    child: Text(title, style: titleStyle),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (indexNumber != null) ...[
                        _buildIndexBadge(indexNumber!),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: indexNumber != null ? 1 : 0,
                          ),
                          child: Text(title, style: titleStyle),
                        ),
                      ),
                    ],
                  ),
                  statusPill!,
                ],
              ),
            ),
          if (formula != null && formula.isNotEmpty) ...[
            const SizedBox(height: 7),
            ContextualLookupText.plain(
              formula,
              style: designText(
                15.5,
                weight: FontWeight.w600,
                color: AppColors.grey900,
                height: 1.48,
              ),
            ),
          ],
          if (evidence.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.grey0,
                borderRadius: AppRadius.tagRadius,
                border: Border.all(color: AppColors.grey100),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 3,
                      decoration: BoxDecoration(
                        color: accentBar,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ContextualLookupText.plain(
                        '“$evidence”',
                        style: designText(
                          14,
                          color: AppColors.grey900,
                          height: 1.48,
                        ).copyWith(fontStyle: FontStyle.italic),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (feedback.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(
              feedback,
              style: designText(13.5, color: AppColors.grey800, height: 1.48),
            ),
          ],
        ],
      ),
    );
  }
}

enum WritingHistorySheetActionType { viewEvaluation, loadIntoEditor }

class WritingHistorySheetAction {
  const WritingHistorySheetAction({required this.type, required this.record});

  final WritingHistorySheetActionType type;
  final WritingSubmissionRecord record;
}

/// Mở Bottom Sheet hiển thị toàn bộ các lần viết đã lưu của chủ đề hiện tại.
Future<WritingHistorySheetAction?> showWritingTopicHistorySheet({
  required BuildContext context,
  required WritingPracticeItem item,
  required List<WritingSubmissionRecord> submissions,
}) {
  return showModalBottomSheet<WritingHistorySheetAction>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.grey25,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) =>
        _WritingTopicHistorySheetContent(item: item, submissions: submissions),
  );
}

class _WritingTopicHistorySheetContent extends StatelessWidget {
  const _WritingTopicHistorySheetContent({
    required this.item,
    required this.submissions,
  });

  final WritingPracticeItem item;
  final List<WritingSubmissionRecord> submissions;

  (Color bg, Color ink) _scoreColors(LevelEvaluationStatus status) {
    switch (status) {
      case LevelEvaluationStatus.exceedsExpectations:
        return (AppColors.success0, AppColors.success200);
      case LevelEvaluationStatus.meetsExpectations:
        return (AppColors.primary25, AppColors.primary700);
      case LevelEvaluationStatus.needsImprovement:
        return (AppColors.warning0, const Color(0xFF9A5500));
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: const BoxDecoration(
              color: AppColors.grey0,
              border: Border(bottom: BorderSide(color: AppColors.grey100)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 10),
                  decoration: const BoxDecoration(
                    color: Color(0xFFCBD6DF),
                    borderRadius: AppRadius.pill,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 10, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bài đã viết · Chủ đề này',
                              style: designHeading(
                                18,
                                height: 1.25,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.displayTitle} · ${submissions.length} lần viết',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: designText(
                                13,
                                color: AppColors.grey800,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: IconButton(
                          tooltip: 'Đóng',
                          padding: EdgeInsets.zero,
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.grey50,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.grey800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                child: submissions.isEmpty
                    ? _buildEmptyState()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < submissions.length; i++) ...[
                            if (i > 0) const SizedBox(height: 12),
                            _buildSubmissionCard(
                              context,
                              submissions[i],
                              isLatest: i == 0,
                            ),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.grey100),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Chưa có bài viết nào cho chủ đề này',
            textAlign: TextAlign.center,
            style: designText(
              15,
              weight: FontWeight.w600,
              color: AppColors.grey900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sau khi gửi bài để AI đánh giá, tất cả các lần viết của chủ đề này sẽ được lưu tại đây để bạn theo dõi tiến bộ.',
            textAlign: TextAlign.center,
            style: designText(13.5, color: AppColors.grey800, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmissionCard(
    BuildContext context,
    WritingSubmissionRecord sub, {
    required bool isLatest,
  }) {
    final levelEval = sub.evaluation.levelEvaluation;
    final (pillBg, pillInk) = _scoreColors(levelEval.status);
    final score = sub.evaluation.overallScore;
    final words = wordCount(sub.essay);
    final timeLabel = formatWritingSubmissionTime(sub.submittedAt);
    final trimmedEssay = sub.essay.trim();

    return Container(
      key: ValueKey('topicHistoryCard_${sub.id}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey100),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A142A1C),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lần ${sub.attemptNumber}',
                      style: designHeading(
                        14.5,
                        height: 1.25,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (isLatest) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: AppRadius.xsRadius,
                        ),
                        child: Text(
                          'Mới nhất',
                          style: designText(
                            11,
                            weight: FontWeight.w700,
                            color: AppColors.primary700,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: AppRadius.pill,
                  ),
                  child: Text(
                    '${score.toStringAsFixed(1)}/10 · ${levelEval.labelVi}',
                    style: designText(
                      12.5,
                      weight: FontWeight.w700,
                      color: pillInk,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            trimmedEssay.isEmpty ? timeLabel : '$timeLabel · $words từ',
            style: designText(12.5, color: AppColors.grey700, height: 1.35),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.grey25,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE9EEF4)),
            ),
            child: Text(
              trimmedEssay.isNotEmpty
                  ? trimmedEssay
                  : 'Không còn nội dung bài nộp này.',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: designText(13.5, color: AppColors.grey900, height: 1.48),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SheetActionChip(
                key: ValueKey('topicHistoryView_${sub.id}'),
                icon: Icons.auto_awesome_rounded,
                label: 'Xem đánh giá AI',
                primary: true,
                onTap: () => Navigator.of(context).pop(
                  WritingHistorySheetAction(
                    type: WritingHistorySheetActionType.viewEvaluation,
                    record: sub,
                  ),
                ),
              ),
              if (trimmedEssay.isNotEmpty)
                _SheetActionChip(
                  key: ValueKey('topicHistoryLoad_${sub.id}'),
                  icon: Icons.replay_rounded,
                  label: 'Đưa vào khung viết',
                  primary: false,
                  onTap: () => Navigator.of(context).pop(
                    WritingHistorySheetAction(
                      type: WritingHistorySheetActionType.loadIntoEditor,
                      record: sub,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SheetActionChip extends StatelessWidget {
  const _SheetActionChip({
    super.key,
    required this.icon,
    required this.label,
    required this.primary,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = primary ? AppColors.primary25 : AppColors.grey0;
    final border = primary ? AppColors.primary200 : AppColors.grey200;
    final fg = primary ? AppColors.primary700 : AppColors.grey800;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.tagRadius,
        side: BorderSide(color: border),
      ),
      child: InkWell(
        borderRadius: AppRadius.tagRadius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 38),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: designText(
                    13,
                    weight: FontWeight.w600,
                    color: fg,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
