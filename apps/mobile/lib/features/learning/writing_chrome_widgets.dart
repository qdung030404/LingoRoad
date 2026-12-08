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

part 'writing_chrome_tabs.dart';
part 'writing_chrome_history_sheet.dart';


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

