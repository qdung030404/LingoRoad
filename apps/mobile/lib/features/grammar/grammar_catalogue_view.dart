import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart'
    show FigmaAsset, designHeading, designText;
import '../../shared/soft_botanical_header.dart' show kBotanicalSpringCurve;
import '../learning/learning_controller.dart';
import '../learning/learning_pages.dart' show LearningError;
import '../learning/learning_widgets.dart' show LearningPill, previewPush;
import 'grammar_catalogue_labels.dart';
import 'grammar_controller.dart';
import 'grammar_repository.dart';
import 'grammar_topic_detail_page.dart';

const Color _kTreeLineColor = Color(0xFFD5DCE6);
const Color _kExpandedCardBorder = Color(0xFFD2DAE6);
const Duration _kGroupTransitionDuration = Duration(milliseconds: 240);
const Curve _kGroupTransitionCurve = Curves.easeInOutCubic;

IconData _groupIcon(String code) {
  if (code.contains('tenses')) return Icons.schedule_rounded;
  if (code.contains('questions')) return Icons.help_outline_rounded;
  if (code.contains('quantifiers')) return Icons.pie_chart_outline_rounded;
  if (code.contains('comparatives')) return Icons.compare_arrows_rounded;
  if (code.contains('verb_forms')) return Icons.bolt_rounded;
  if (code.contains('conditionals')) return Icons.call_split_rounded;
  if (code.contains('clauses')) return Icons.account_tree_outlined;
  if (code.contains('discourse')) return Icons.school_outlined;
  return Icons.menu_book_outlined;
}

class _GrammarTreeMetrics {
  const _GrammarTreeMetrics({
    required this.compact,
    required this.cardPadX,
    required this.cardPadY,
    required this.iconSize,
    required this.iconRadius,
    required this.iconSvgSize,
    required this.iconGap,
    required this.chevronBoxSize,
    required this.treeIndent,
    required this.treeRight,
    required this.leafPadX,
    required this.leafGap,
    required this.leafLvlWidth,
    required this.leafLvlHeight,
    required this.leafLvlFontSize,
    required this.leafTitleSize,
    required this.leafIndSize,
  });

  factory _GrammarTreeMetrics.of(BuildContext context) {
    final bool compact = MediaQuery.sizeOf(context).width < 360;
    if (compact) {
      return const _GrammarTreeMetrics(
        compact: true,
        cardPadX: 12,
        cardPadY: 14,
        iconSize: 40,
        iconRadius: 11,
        iconSvgSize: 19,
        iconGap: 11,
        chevronBoxSize: 26,
        treeIndent: 40,
        treeRight: 10,
        leafPadX: 8,
        leafGap: 7,
        leafLvlWidth: 24,
        leafLvlHeight: 19,
        leafLvlFontSize: 10,
        leafTitleSize: 13.0,
        leafIndSize: 18,
      );
    }
    return const _GrammarTreeMetrics(
      compact: false,
      cardPadX: 16,
      cardPadY: 18,
      iconSize: 52,
      iconRadius: 12,
      iconSvgSize: 24,
      iconGap: 14,
      chevronBoxSize: 30,
      treeIndent: 52,
      treeRight: 14,
      leafPadX: 11,
      leafGap: 9,
      leafLvlWidth: 28,
      leafLvlHeight: 21,
      leafLvlFontSize: 10.5,
      leafTitleSize: 14.2,
      leafIndSize: 21,
    );
  }

  final bool compact;
  final double cardPadX;
  final double cardPadY;
  final double iconSize;
  final double iconRadius;
  final double iconSvgSize;
  final double iconGap;
  final double chevronBoxSize;
  final double treeIndent;
  final double treeRight;
  final double leafPadX;
  final double leafGap;
  final double leafLvlWidth;
  final double leafLvlHeight;
  final double leafLvlFontSize;
  final double leafTitleSize;
  final double leafIndSize;

  double get spineX => cardPadX + iconSize / 2;
  double get iconBottomY => cardPadY + 1 + iconSize;
}

class GrammarCatalogueView extends StatefulWidget {
  const GrammarCatalogueView({
    super.key,
    required this.controller,
    this.learningController,
    this.placementCefr,
    this.showPreviousLevels = false,
    this.onTogglePreviousLevels,
    this.asSliver = false,
    this.externalSearchOpen,
  });

  final GrammarController controller;
  final LearningController? learningController;
  final String? placementCefr;
  final bool showPreviousLevels;
  final VoidCallback? onTogglePreviousLevels;
  final bool asSliver;
  final ValueNotifier<bool>? externalSearchOpen;

  @override
  State<GrammarCatalogueView> createState() => _GrammarCatalogueViewState();
}

sealed class _GrammarListEntry {
  const _GrammarListEntry();

  String get code;
}

class _GrammarGroupHeaderEntry extends _GrammarListEntry {
  const _GrammarGroupHeaderEntry({
    required this.filteredGroup,
    required this.totalInGroup,
    required this.expanded,
    required this.branchesVisible,
    required this.topGap,
    required this.description,
    required this.cefrSpan,
    required this.doneCount,
    required this.inProgressCount,
  });
  final GrammarFilteredGroup filteredGroup;
  final int totalInGroup;
  final bool expanded;
  final bool branchesVisible;
  final double topGap;
  final String description;
  final String cefrSpan;
  final int doneCount;
  final int inProgressCount;

  @override
  String get code => filteredGroup.group.code;
}

class _GrammarTopicRowEntry extends _GrammarListEntry {
  const _GrammarTopicRowEntry({
    required this.topic,
    required this.showCefrBadge,
    required this.isFirst,
    required this.isLast,
    required this.interactive,
    required this.sizeFactor,
  });
  final GrammarTreeNode topic;
  final bool showCefrBadge;
  final bool isFirst;
  final bool isLast;
  final bool interactive;
  final Animation<double>? sizeFactor;

  @override
  String get code => topic.code;
}

typedef _ExpansionScope = (GrammarController, String?, String?, String);

class _GrammarCatalogueViewState extends State<GrammarCatalogueView>
    with TickerProviderStateMixin<GrammarCatalogueView> {
  final TextEditingController _searchTextController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final OverlayPortalController _menuController = OverlayPortalController();
  final LayerLink _dropdownLink = LayerLink();
  final Map<String, AnimationController> _expansionControllers =
      <String, AnimationController>{};
  _ExpansionScope? _animatedScope;
  bool _showSearch = false;

  _ExpansionScope _scopeFor(GrammarController ctrl) =>
      (ctrl, ctrl.minimumVisibleCefr, ctrl.selectedCefr, ctrl.searchQuery);

  bool get _hasPreviousLevels =>
      GrammarController.cefrRank(widget.placementCefr) > 0;

  bool get _hidingPreviousLevels =>
      !widget.showPreviousLevels && _hasPreviousLevels;

  void _syncMinimumVisibleCefr() {
    final String? target = _hidingPreviousLevels ? widget.placementCefr : null;
    widget.controller.setMinimumVisibleCefr(target, notify: false);
  }

  @override
  void initState() {
    super.initState();
    _syncMinimumVisibleCefr();
    if (widget.externalSearchOpen case final ValueNotifier<bool> ext) {
      _showSearch = ext.value;
      ext.addListener(_onExternalSearchChanged);
    }
    widget.controller.load();
  }

  @override
  void didUpdateWidget(covariant GrammarCatalogueView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalSearchOpen != widget.externalSearchOpen) {
      oldWidget.externalSearchOpen?.removeListener(_onExternalSearchChanged);
      if (widget.externalSearchOpen case final ValueNotifier<bool> ext) {
        ext.addListener(_onExternalSearchChanged);
        if (_showSearch != ext.value) {
          _applySearchOpen(ext.value);
        }
      }
    }
    if (oldWidget.controller != widget.controller) {
      _syncMinimumVisibleCefr();
      widget.controller.load();
    } else if (oldWidget.placementCefr != widget.placementCefr ||
        oldWidget.showPreviousLevels != widget.showPreviousLevels) {
      _syncMinimumVisibleCefr();
    }
  }

  @override
  void dispose() {
    widget.externalSearchOpen?.removeListener(_onExternalSearchChanged);
    for (final AnimationController animation in _expansionControllers.values) {
      animation.dispose();
    }
    _searchTextController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onExternalSearchChanged() {
    final bool next = widget.externalSearchOpen?.value ?? false;
    if (!mounted || next == _showSearch) return;
    _applySearchOpen(next);
  }

  void _applySearchOpen(bool open) {
    setState(() => _showSearch = open);
    if (open) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    } else {
      _searchTextController.clear();
      widget.controller.setSearchQuery('');
    }
  }

  void _toggleGroup(GrammarController ctrl, String code) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _animatedScope = null;
      ctrl.toggleGroup(code);
      return;
    }
    final _ExpansionScope scope = _scopeFor(ctrl);
    if (_animatedScope != scope) {
      for (final AnimationController animation
          in _expansionControllers.values) {
        animation.stop();
      }
      _animatedScope = scope;
    }
    final bool expanded = ctrl.isGroupExpanded(code);
    final AnimationController animation = _expansionControllers.putIfAbsent(
      code,
      () =>
          AnimationController(
            vsync: this,
            duration: _kGroupTransitionDuration,
            value: expanded ? 1 : 0,
          )..addStatusListener((AnimationStatus status) {
            if (status == AnimationStatus.dismissed ||
                status == AnimationStatus.completed) {
              setState(() {});
            }
          }),
    );
    if (expanded) {
      animation.reverse(from: animation.isAnimating ? null : 1);
    } else {
      animation.forward(from: animation.isAnimating ? null : 0);
    }
    ctrl.toggleGroup(code);
  }

  void _toggleMenu() {
    if (_menuController.isShowing) {
      _menuController.hide();
    } else {
      _menuController.show();
    }
    setState(() {});
  }

  void _closeMenu() {
    if (_menuController.isShowing) {
      _menuController.hide();
      setState(() {});
    }
  }

  void _toggleSearch(GrammarController ctrl) {
    setState(() => _showSearch = !_showSearch);
    if (_showSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    } else {
      _searchTextController.clear();
      ctrl.setSearchQuery('');
    }
  }

  Future<void> _openTopic(GrammarTreeNode topic) async {
    _closeMenu();
    if (topic.learnerStatus == 'LOCKED') {
      final List<GrammarTreeNode> prereqs = widget.controller
          .uncompletedPrerequisites(
            topic,
            minimumBlockingCefr: widget.placementCefr,
          );
      if (prereqs.isNotEmpty) {
        final GrammarTreeNode? target = await showGrammarLockedDialog(
          context: context,
          prerequisites: prereqs,
        );
        if (!mounted || target == null) return;
        _pushDetail(target.code, target.titleVi, target.cefrLevel);
        return;
      }
    }
    _pushDetail(topic.code, topic.titleVi, topic.cefrLevel);
  }

  void _pushDetail(String code, String titleVi, String cefrLevel) {
    previewPush<void>(
      context,
      GrammarTopicDetailPage(
        controller: widget.controller,
        topicCode: code,
        initialTitleVi: titleVi,
        initialCefrLevel: cefrLevel,
        learningController: widget.learningController,
        placementCefr: widget.placementCefr,
      ),
    );
  }

  String _previousRangeLabel() {
    final int minRank = GrammarController.cefrRank(widget.placementCefr);
    if (minRank <= 0) return 'A1';
    final List<String> prev = kCefrLevels
        .where((String l) => GrammarController.cefrRank(l) < minRank)
        .toList();
    if (prev.isEmpty) return 'A1';
    if (prev.length == 1) return prev.first;
    return '${prev.first}–${prev.last}';
  }

  List<_GrammarListEntry> _flattenEntries(
    GrammarController ctrl,
    List<GrammarFilteredGroup> groups,
  ) {
    const double groupGap = 12.0;
    final List<_GrammarListEntry> entries = <_GrammarListEntry>[];
    final bool animate =
        !MediaQuery.disableAnimationsOf(context) &&
        _animatedScope == _scopeFor(ctrl);
    for (int gIndex = 0; gIndex < groups.length; gIndex++) {
      final GrammarFilteredGroup fg = groups[gIndex];
      final bool expanded = ctrl.isGroupExpanded(fg.group.code);
      final AnimationController? animation = animate
          ? _expansionControllers[fg.group.code]
          : null;
      final bool animating = animation?.isAnimating ?? false;
      final bool branchesVisible =
          expanded ||
          (animating && animation!.status == AnimationStatus.reverse);
      final Animation<double>? sizeFactor = branchesVisible && animating
          ? animation!.drive(CurveTween(curve: _kGroupTransitionCurve))
          : null;
      final int totalInGroup = ctrl.totalCountForGroup(fg.group.code);
      final List<String> distinctLevels =
          fg.topics.map((GrammarTreeNode t) => t.cefrLevel).toSet().toList()
            ..sort(
              (String a, String b) => GrammarController.cefrRank(
                a,
              ).compareTo(GrammarController.cefrRank(b)),
            );
      final String cefrSpan = distinctLevels.length > 1
          ? '${distinctLevels.first}–${distinctLevels.last}'
          : (distinctLevels.isNotEmpty ? distinctLevels.first : '');
      final int doneCount = fg.topics
          .where((GrammarTreeNode t) => t.learnerStatus == 'COMPLETED')
          .length;
      final int inProgressCount = fg.topics
          .where((GrammarTreeNode t) => t.learnerStatus == 'IN_PROGRESS')
          .length;
      final bool showLeafCefr =
          ctrl.selectedCefr == null && distinctLevels.length > 1;
      final String description = describeGrammarGroup(
        fg.group,
        fg.topics,
        totalInGroup > 0 ? totalInGroup : fg.topics.length,
        searchQuery: ctrl.searchQuery,
      );

      entries.add(
        _GrammarGroupHeaderEntry(
          filteredGroup: fg,
          totalInGroup: totalInGroup > 0 ? totalInGroup : fg.topics.length,
          expanded: expanded,
          branchesVisible: branchesVisible,
          topGap: gIndex > 0 ? groupGap : 0,
          description: description,
          cefrSpan: cefrSpan,
          doneCount: doneCount,
          inProgressCount: inProgressCount,
        ),
      );
      if (branchesVisible) {
        for (int tIndex = 0; tIndex < fg.topics.length; tIndex++) {
          entries.add(
            _GrammarTopicRowEntry(
              topic: fg.topics[tIndex],
              showCefrBadge: showLeafCefr,
              isFirst: tIndex == 0,
              isLast: tIndex == fg.topics.length - 1,
              interactive: expanded,
              sizeFactor: sizeFactor,
            ),
          );
        }
      }
    }
    return entries;
  }

  Widget _buildEntryWidget(
    GrammarController ctrl,
    _GrammarTreeMetrics metrics,
    _GrammarListEntry entry,
  ) {
    return switch (entry) {
      _GrammarGroupHeaderEntry(
        :final filteredGroup,
        :final totalInGroup,
        :final expanded,
        :final branchesVisible,
        :final topGap,
        :final description,
        :final cefrSpan,
        :final doneCount,
        :final inProgressCount,
      ) =>
        Padding(
          padding: EdgeInsets.only(top: topGap),
          child: _GrammarGroupHeaderBox(
            metrics: metrics,
            filteredGroup: filteredGroup,
            totalInGroup: totalInGroup,
            expanded: expanded,
            branchesVisible: branchesVisible,
            description: description,
            cefrSpan: cefrSpan,
            doneCount: doneCount,
            inProgressCount: inProgressCount,
            onToggle: () => _toggleGroup(ctrl, filteredGroup.group.code),
          ),
        ),
      _GrammarTopicRowEntry(
        :final topic,
        :final showCefrBadge,
        :final isFirst,
        :final isLast,
        :final interactive,
        :final sizeFactor,
      ) =>
        SizeTransition(
          sizeFactor: sizeFactor ?? kAlwaysCompleteAnimation,
          alignment: Alignment.topCenter,
          child: ExcludeFocus(
            excluding: !interactive,
            child: ExcludeSemantics(
              excluding: !interactive,
              child: IgnorePointer(
                ignoring: !interactive,
                child: _GrammarGroupTopicBox(
                  metrics: metrics,
                  topic: topic,
                  showCefrBadge: showCefrBadge,
                  isFirst: isFirst,
                  isLast: isLast,
                  onTap: () => _openTopic(topic),
                ),
              ),
            ),
          ),
        ),
    };
  }

  Widget _buildControlsColumn(
    GrammarController ctrl,
    List<GrammarFilteredGroup> groups,
  ) {
    final int filteredLeafCount = groups.fold<int>(
      0,
      (int sum, GrammarFilteredGroup g) => sum + g.topics.length,
    );

    final Duration animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildFilterRow(ctrl),
        AnimatedSize(
          duration: animDuration,
          curve: kBotanicalSpringCurve,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: animDuration,
            switchInCurve: kBotanicalSpringCurve,
            switchOutCurve: Curves.easeOut,
            child: _showSearch
                ? Padding(
                    key: const ValueKey<String>('grammar-search-box-open'),
                    padding: const EdgeInsets.only(top: 10),
                    child: _buildSearchInput(ctrl),
                  )
                : const SizedBox.shrink(
                    key: ValueKey<String>('grammar-search-box-closed'),
                  ),
          ),
        ),
        if (_hidingPreviousLevels) ...<Widget>[
          const SizedBox(height: 10),
          _buildResultBar(groups.length, filteredLeafCount),
        ],
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildFilterRow(GrammarController ctrl) {
    final bool compact = MediaQuery.sizeOf(context).width < 360;
    final bool selected = ctrl.selectedCefr != null;
    final Color fg = selected ? AppColors.grey0 : AppColors.grey900;
    final String buttonLabel = selected
        ? 'Cấp độ ${ctrl.selectedCefr}'
        : _hidingPreviousLevels
        ? 'Bậc ${widget.placementCefr}–C2'
        : 'Tất cả';
    final Duration animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    // Lock trigger pill and search button to the same height across all filter
    // labels ("Tất cả", "Cấp độ A1", "Bậc ...") regardless of Vietnamese glyphs.
    final double controlHeight =
        MediaQuery.textScalerOf(context).scale(13.5) > 22 ? 52.0 : 44.0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      spacing: 8,
      children: <Widget>[
        Flexible(
          child: OverlayPortal(
            controller: _menuController,
            overlayChildBuilder: (BuildContext _) => Stack(
              children: <Widget>[
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _closeMenu,
                  ),
                ),
                CompositedTransformFollower(
                  link: _dropdownLink,
                  showWhenUnlinked: false,
                  targetAnchor: Alignment.bottomLeft,
                  followerAnchor: Alignment.topLeft,
                  offset: const Offset(0, 6),
                  child: _buildDropdownMenuCard(ctrl),
                ),
              ],
            ),
            child: CompositedTransformTarget(
              link: _dropdownLink,
              child: AnimatedContainer(
                duration: animDuration,
                curve: Curves.easeOutCubic,
                height: controlHeight,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary700 : AppColors.grey0,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    key: const ValueKey<String>('grammar-cefr-dropdown'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: _toggleMenu,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary700
                              : AppColors.grey200,
                        ),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 11 : 13,
                        ),
                        child: AnimatedSize(
                          duration: animDuration,
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.centerLeft,
                          child: TweenAnimationBuilder<Color?>(
                            tween: ColorTween(end: fg),
                            duration: animDuration,
                            curve: Curves.easeOutCubic,
                            builder: (BuildContext context, Color? animFg, _) {
                              final Color resolvedFg = animFg ?? fg;
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    Icons.tune_rounded,
                                    size: 16,
                                    color: resolvedFg,
                                  ),
                                  const SizedBox(width: 7),
                                  Flexible(
                                    child: _FilterFadeGlideText(
                                      text: buttonLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: AppTextStyles.fontFamily,
                                        fontFamilyFallback:
                                            AppTextStyles.fontFallback,
                                        fontSize: compact ? 12.5 : 13.5,
                                        fontWeight: FontWeight.w600,
                                        height: 1.15,
                                        color: resolvedFg,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  AnimatedRotation(
                                    turns: _menuController.isShowing ? 0.5 : 0,
                                    duration: animDuration,
                                    curve: Curves.easeOutCubic,
                                    child: Icon(
                                      Icons.expand_more_rounded,
                                      size: 16,
                                      color: resolvedFg,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.externalSearchOpen == null)
          AnimatedContainer(
            duration: animDuration,
            curve: Curves.easeOutCubic,
            width: controlHeight,
            height: controlHeight,
            decoration: BoxDecoration(
              color: _showSearch ? AppColors.primary700 : AppColors.primary25,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                key: const ValueKey<String>('grammar-search-toggle'),
                borderRadius: BorderRadius.circular(10),
                onTap: () => _toggleSearch(ctrl),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _showSearch
                          ? AppColors.primary700
                          : AppColors.primary100,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.search_rounded,
                      size: 20,
                      color:
                          _showSearch ? AppColors.grey0 : AppColors.primary800,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDropdownMenuCard(GrammarController ctrl) {
    final int minRank = _hidingPreviousLevels
        ? GrammarController.cefrRank(widget.placementCefr)
        : 0;
    final List<String> visibleLevels = kCefrLevels
        .where((String l) => GrammarController.cefrRank(l) >= minRank)
        .toList();
    final String allRangeLabel = _hidingPreviousLevels
        ? 'Bậc ${widget.placementCefr}–C2 (mặc định)'
        : 'Tất cả';
    final int prevCount = kCefrLevels
        .where(
          (String l) =>
              GrammarController.cefrRank(l) <
              GrammarController.cefrRank(widget.placementCefr),
        )
        .fold<int>(0, (int sum, String l) => sum + ctrl.countForLevel(l));

    final Duration animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: animDuration,
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double t, Widget? child) {
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(
            alignment: Alignment.topLeft,
            scale: 0.94 + 0.06 * t,
            child: child,
          ),
        );
      },
      child: Material(
        elevation: 8,
        shadowColor: const Color(0x281A2029),
        color: AppColors.grey0,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(
            minWidth: 236,
            maxWidth: 272,
            maxHeight: 400,
          ),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: AppBorders.hairline(),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _DropdownOptionRow(
                  key: const ValueKey<String>('grammar-filter-ALL'),
                  label: allRangeLabel,
                  count: ctrl.visibleLeafCount,
                  selected: ctrl.selectedCefr == null,
                  onTap: () {
                    ctrl.setSelectedCefr(null);
                    _closeMenu();
                  },
                ),
                for (final String lvl in visibleLevels)
                  _DropdownOptionRow(
                    key: ValueKey<String>('grammar-filter-$lvl'),
                    label: 'Cấp độ $lvl',
                    count: ctrl.countForLevel(lvl),
                    selected: ctrl.selectedCefr == lvl,
                    onTap: () {
                      ctrl.setSelectedCefr(
                        ctrl.selectedCefr == lvl ? null : lvl,
                      );
                      _closeMenu();
                    },
                  ),
                if (_hasPreviousLevels &&
                    widget.onTogglePreviousLevels != null) ...[
                  const Divider(height: 10, color: AppColors.grey100),
                  Material(
                    color: const Color(0xFFF4FAF6),
                    borderRadius: BorderRadius.circular(9),
                    child: InkWell(
                      key: const Key('grammarTogglePreviousLevels'),
                      borderRadius: BorderRadius.circular(9),
                      onTap: widget.onTogglePreviousLevels,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                widget.showPreviousLevels
                                    ? 'Ẩn ${_previousRangeLabel()} ($prevCount)'
                                    : 'Hiện ${_previousRangeLabel()} ($prevCount)',
                                style: const TextStyle(
                                  fontFamily: AppTextStyles.fontFamily,
                                  fontFamilyFallback:
                                      AppTextStyles.fontFallback,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 34,
                            height: 20,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: widget.showPreviousLevels
                                  ? AppColors.primary600
                                  : const Color(0xFFCBD5E1),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            alignment: widget.showPreviousLevels
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              width: 16,
                              height: 16,
                              decoration: const BoxDecoration(
                                color: AppColors.grey0,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
  }

  Widget _buildSearchInput(GrammarController ctrl) {
    final BorderRadius fieldRadius = widget.externalSearchOpen != null
        ? AppRadius.pill
        : BorderRadius.circular(12);
    return TextField(
      key: const ValueKey<String>('grammar-search-input'),
      controller: _searchTextController,
      focusNode: _searchFocusNode,
      onChanged: (String value) => ctrl.setSearchQuery(value, debounce: true),
      style: AppTextStyles.body.copyWith(fontSize: 13.5),
      decoration: InputDecoration(
        hintText: 'Tìm cấu trúc (VD: Hiện tại hoàn thành, Bị động...)',
        hintStyle: AppTextStyles.body.copyWith(
          color: AppColors.grey500,
          fontSize: 13.5,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.primary600,
          size: 19,
        ),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _searchTextController,
          builder: (BuildContext context, TextEditingValue value, _) =>
              value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  key: const ValueKey<String>('grammar-search-clear'),
                  onPressed: () {
                    _searchTextController.clear();
                    ctrl.setSearchQuery('');
                  },
                  icon: Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: AppColors.grey50,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: AppColors.grey700,
                    ),
                  ),
                ),
        ),
        filled: true,
        fillColor: AppColors.surfaceLight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: const BorderSide(color: AppColors.grey200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: const BorderSide(color: AppColors.grey200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: const BorderSide(color: AppColors.primary500, width: 1.4),
        ),
      ),
    );
  }

  Widget _buildResultBar(int groupCount, int leafCount) {
    return Align(
      alignment: Alignment.centerRight,
      child: Text(
        'Đang ẩn ${_previousRangeLabel()}',
        style: const TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontFamilyFallback: AppTextStyles.fontFallback,
          fontSize: 12,
          color: AppColors.grey600,
        ),
      ),
    );
  }

  Widget _buildEmptyFilterState(GrammarController ctrl) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.allLg,
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.hairline(),
      ),
      child: Column(
        children: <Widget>[
          const Text(
            'Không tìm thấy cấu trúc phù hợp',
            style: AppTextStyles.bodyStrong,
            textAlign: TextAlign.center,
          ),
          AppSpacing.gapXs,
          Text(
            'Thử từ khóa khác hoặc đặt lại bộ lọc bậc CEFR.',
            style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
            textAlign: TextAlign.center,
          ),
          AppSpacing.gapMd,
          CustomAppButton(
            key: const ValueKey<String>('grammar-reset-filters'),
            text: 'Xóa bộ lọc',
            isSecondary: true,
            onPressed: () {
              _searchTextController.clear();
              ctrl.clearFilters();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, _) {
        final GrammarController ctrl = widget.controller;

        if (ctrl.loading && !ctrl.loaded) {
          const loadingBox = Padding(
            padding: AppSpacing.allLg,
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary500),
            ),
          );
          return widget.asSliver
              ? const SliverToBoxAdapter(child: loadingBox)
              : loadingBox;
        }

        if (ctrl.error != null && ctrl.totalLeafCount == 0) {
          final errorBox = LearningError(
            ctrl.error!,
            retry: () => ctrl.load(force: true),
          );
          return widget.asSliver
              ? SliverToBoxAdapter(child: errorBox)
              : errorBox;
        }

        if (ctrl.loaded && ctrl.totalLeafCount == 0) {
          final emptyBox = Container(
            width: double.infinity,
            padding: AppSpacing.allLg,
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: AppRadius.cardRadius,
              border: AppBorders.hairline(),
            ),
            child: Column(
              children: <Widget>[
                const Text(
                  'Chưa có dữ liệu cấu trúc ngữ pháp.',
                  style: AppTextStyles.body,
                  textAlign: TextAlign.center,
                ),
                AppSpacing.gapMd,
                CustomAppButton(
                  text: 'Tải lại',
                  isSecondary: true,
                  onPressed: () => ctrl.load(force: true),
                ),
              ],
            ),
          );
          return widget.asSliver
              ? SliverToBoxAdapter(child: emptyBox)
              : emptyBox;
        }

        final List<GrammarFilteredGroup> groups = ctrl.visibleGroups;
        final Widget controls = _buildControlsColumn(ctrl, groups);
        final String filterKey =
            '${ctrl.selectedCefr ?? "all"}|${widget.showPreviousLevels}|${ctrl.searchQuery.trim()}';

        if (groups.isEmpty) {
          final Widget emptyFilter = _FilterRevealBox(
            filterKey: filterKey,
            child: _buildEmptyFilterState(ctrl),
          );
          if (widget.asSliver) {
            return SliverMainAxisGroup(
              slivers: <Widget>[
                SliverToBoxAdapter(child: controls),
                SliverToBoxAdapter(child: emptyFilter),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[controls, emptyFilter],
          );
        }

        final _GrammarTreeMetrics metrics = _GrammarTreeMetrics.of(context);
        final List<_GrammarListEntry> entries = _flattenEntries(ctrl, groups);
        final Map<String, int> indices = <String, int>{
          for (int index = 0; index < entries.length; index++)
            entries[index].code: index,
        };
        int? entryIndex(Key key) =>
            key is ValueKey<String> ? indices[key.value] : null;
        Widget buildEntry(
          BuildContext context,
          int index, [
          Animation<double>? reveal,
        ]) {
          final _GrammarListEntry entry = entries[index];
          final Widget child = KeyedSubtree(
            key: ValueKey<String>(entry.code),
            child: _buildEntryWidget(ctrl, metrics, entry),
          );
          if (reveal == null) return child;
          return AnimatedBuilder(
            animation: reveal,
            builder: (BuildContext context, Widget? built) => Transform.translate(
              offset: Offset(0, 12 * (1 - reveal.value)),
              child: built,
            ),
            child: child,
          );
        }

        if (widget.asSliver) {
          return SliverMainAxisGroup(
            slivers: <Widget>[
              SliverToBoxAdapter(child: controls),
              _SliverFilterReveal(
                filterKey: filterKey,
                sliverBuilder:
                    (BuildContext context, Animation<double> reveal) =>
                        SliverList.builder(
                          itemCount: entries.length,
                          findChildIndexCallback: entryIndex,
                          itemBuilder: (BuildContext ctx, int index) =>
                              buildEntry(ctx, index, reveal),
                        ),
              ),
            ],
          );
        }

        final bool hasAncestorScroll = Scrollable.maybeOf(context) != null;
        if (hasAncestorScroll) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              controls,
              _FilterRevealBox(
                filterKey: filterKey,
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: entries.length,
                  findChildIndexCallback: entryIndex,
                  itemBuilder: buildEntry,
                ),
              ),
            ],
          );
        }

        return CustomScrollView(
          slivers: <Widget>[
            SliverToBoxAdapter(child: controls),
            _SliverFilterReveal(
              filterKey: filterKey,
              sliverBuilder:
                  (BuildContext context, Animation<double> reveal) =>
                      SliverList.builder(
                        itemCount: entries.length,
                        findChildIndexCallback: entryIndex,
                        itemBuilder: (BuildContext ctx, int index) =>
                            buildEntry(ctx, index, reveal),
                      ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterRevealBox extends StatefulWidget {
  const _FilterRevealBox({required this.filterKey, required this.child});

  final String filterKey;
  final Widget child;

  @override
  State<_FilterRevealBox> createState() => _FilterRevealBoxState();
}

class _FilterRevealBoxState extends State<_FilterRevealBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.15,
    end: 1,
  ).animate(_curved);

  @override
  void didUpdateWidget(covariant _FilterRevealBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filterKey != widget.filterKey) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: AnimatedBuilder(
        animation: _curved,
        builder: (BuildContext context, Widget? child) => Transform.translate(
          offset: Offset(0, 12 * (1 - _curved.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

class _SliverFilterReveal extends StatefulWidget {
  const _SliverFilterReveal({
    required this.filterKey,
    required this.sliverBuilder,
  });

  final String filterKey;
  final Widget Function(BuildContext context, Animation<double> reveal)
  sliverBuilder;

  @override
  State<_SliverFilterReveal> createState() => _SliverFilterRevealState();
}

class _SliverFilterRevealState extends State<_SliverFilterReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.15,
    end: 1,
  ).animate(_curved);

  @override
  void didUpdateWidget(covariant _SliverFilterReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filterKey != widget.filterKey) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SliverFadeTransition(
      opacity: _opacity,
      sliver: widget.sliverBuilder(context, _curved),
    );
  }
}

class _FilterFadeGlideText extends StatefulWidget {
  const _FilterFadeGlideText({
    required this.text,
    required this.style,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
  });

  final String text;
  final TextStyle style;
  final int maxLines;
  final TextOverflow overflow;

  @override
  State<_FilterFadeGlideText> createState() => _FilterFadeGlideTextState();
}

class _FilterFadeGlideTextState extends State<_FilterFadeGlideText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: 1,
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.2,
    end: 1,
  ).animate(_curved);

  @override
  void didUpdateWidget(covariant _FilterFadeGlideText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: AnimatedBuilder(
        animation: _curved,
        builder: (BuildContext context, Widget? child) => Transform.translate(
          offset: Offset(0, 4 * (1 - _curved.value)),
          child: child,
        ),
        child: Text(
          widget.text,
          maxLines: widget.maxLines,
          overflow: widget.overflow,
          style: widget.style,
        ),
      ),
    );
  }
}

class _DropdownOptionRow extends StatelessWidget {
  const _DropdownOptionRow({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary25 : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontFamilyFallback: AppTextStyles.fontFallback,
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.primary700 : AppColors.grey900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$count',
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontFamilyFallback: AppTextStyles.fontFallback,
                  fontSize: 12,
                  color: AppColors.grey600,
                  fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GrammarGroupHeaderBox extends StatelessWidget {
  const _GrammarGroupHeaderBox({
    required this.metrics,
    required this.filteredGroup,
    required this.totalInGroup,
    required this.expanded,
    required this.branchesVisible,
    required this.description,
    required this.cefrSpan,
    required this.doneCount,
    required this.inProgressCount,
    required this.onToggle,
  });

  final _GrammarTreeMetrics metrics;
  final GrammarFilteredGroup filteredGroup;
  final int totalInGroup;
  final bool expanded;
  final bool branchesVisible;
  final String description;
  final String cefrSpan;
  final int doneCount;
  final int inProgressCount;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final GrammarTreeNode group = filteredGroup.group;
    final List<GrammarTreeNode> topics = filteredGroup.topics;
    final BorderRadius cardRadius = branchesVisible
        ? const BorderRadius.vertical(top: Radius.circular(18))
        : AppRadius.cardRadius;
    final BorderSide borderSide = BorderSide(
      color: branchesVisible ? _kExpandedCardBorder : AppColors.grey100,
    );
    final String countLabel = topics.length < totalInGroup
        ? '${topics.length}/$totalInGroup chủ điểm'
        : '${topics.length} chủ điểm';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.grey5,
        borderRadius: cardRadius,
        border: Border(
          top: borderSide,
          left: borderSide,
          right: borderSide,
          bottom: branchesVisible ? BorderSide.none : borderSide,
        ),
        boxShadow: branchesVisible
            ? const <BoxShadow>[
                BoxShadow(
                  color: Color(0x0F1A2029),
                  blurRadius: 12,
                  offset: Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: cardRadius,
        child: InkWell(
          key: ValueKey<String>('grammar-group-${group.code}'),
          borderRadius: cardRadius,
          onTap: onToggle,
          child: CustomPaint(
            painter: branchesVisible
                ? _TreeStemPainter(
                    spineX: metrics.spineX,
                    startY: metrics.iconBottomY,
                  )
                : null,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                metrics.cardPadX,
                metrics.cardPadY,
                metrics.cardPadX,
                branchesVisible ? 9.0 : metrics.cardPadY,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: metrics.iconSize,
                    height: metrics.iconSize,
                    margin: const EdgeInsets.only(top: 1),
                    decoration: BoxDecoration(
                      color: AppColors.primary25,
                      borderRadius: BorderRadius.circular(metrics.iconRadius),
                      border: Border.all(
                        color: AppColors.primary100.withValues(alpha: 0.75),
                      ),
                    ),
                    child: Icon(
                      _groupIcon(group.code),
                      color: AppColors.primary700,
                      size: metrics.iconSvgSize,
                    ),
                  ),
                  SizedBox(width: metrics.iconGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    group.titleVi,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: designHeading(
                                      metrics.compact ? 17 : 20,
                                      height: 1.2,
                                    ),
                                  ),
                                  if (description.isNotEmpty) ...<Widget>[
                                    SizedBox(height: metrics.compact ? 6 : 8),
                                    Text(
                                      description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: designText(
                                        metrics.compact ? 13.5 : 15,
                                        color: AppColors.grey800,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: metrics.chevronBoxSize,
                              height: metrics.chevronBoxSize,
                              margin: const EdgeInsets.only(top: 3),
                              decoration: BoxDecoration(
                                color: expanded
                                    ? AppColors.grey50
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                              child: AnimatedRotation(
                                turns: expanded ? 0.5 : 0,
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : _kGroupTransitionDuration,
                                curve: _kGroupTransitionCurve,
                                child: Icon(
                                  Icons.expand_more_rounded,
                                  size: 20,
                                  color: expanded
                                      ? AppColors.grey900
                                      : AppColors.grey700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: metrics.compact ? 12 : 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: <Widget>[
                                  LearningPill(
                                    countLabel,
                                    small: true,
                                    icon: const FigmaAsset(
                                      'practice/imgVuesaxOutlineNoteText',
                                      size: 18,
                                    ),
                                  ),
                                  if (cefrSpan.isNotEmpty)
                                    LearningPill(
                                      cefrSpan,
                                      small: true,
                                      fill: AppColors.primary25,
                                      color: AppColors.primary700,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: metrics.chevronBoxSize,
                              child: Center(
                                child: GrammarGroupProgressRing(
                                  key: ValueKey<String>(
                                    'grammar-group-progress-${group.code}',
                                  ),
                                  doneCount: doneCount,
                                  inProgressCount: inProgressCount,
                                  totalCount: topics.length,
                                  size: metrics.compact ? 24 : 28,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

@visibleForTesting
class GrammarGroupProgressRing extends StatelessWidget {
  const GrammarGroupProgressRing({
    super.key,
    required this.doneCount,
    this.inProgressCount = 0,
    required this.totalCount,
    this.size = 28,
  });

  final int doneCount;
  final int inProgressCount;
  final int totalCount;
  final double size;

  bool get isComplete => totalCount > 0 && doneCount >= totalCount;

  double get progress {
    if (totalCount <= 0) return 0.0;
    if (isComplete) return 1.0;
    if (doneCount <= 0 && inProgressCount <= 0) return 0.0;
    final double weighted = (doneCount + inProgressCount * 0.5) / totalCount;
    return weighted.clamp(0.08, 0.95);
  }

  @override
  Widget build(BuildContext context) {
    final String semanticsLabel = isComplete
        ? 'Đã hoàn thành $doneCount trên $totalCount chủ điểm'
        : (doneCount > 0 || inProgressCount > 0)
        ? 'Đã xong $doneCount trên $totalCount chủ điểm'
        : 'Chưa học, 0 trên $totalCount chủ điểm';
    final Duration animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280);

    return Semantics(
      label: semanticsLabel,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: progress),
        duration: animDuration,
        curve: Curves.easeOutCubic,
        builder: (BuildContext context, double animatedProgress, _) {
          return SizedBox(
            width: size,
            height: size,
            child: CustomPaint(
              painter: _GrammarGroupProgressPainter(
                progress: animatedProgress,
                isComplete: isComplete && animatedProgress >= 0.999,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GrammarGroupProgressPainter extends CustomPainter {
  const _GrammarGroupProgressPainter({
    required this.progress,
    required this.isComplete,
  });

  final double progress;
  final bool isComplete;

  @override
  void paint(Canvas canvas, Size size) {
    final double strokeWidth = size.width <= 24 ? 2.2 : 2.4;
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    if (isComplete) {
      final Paint ringPaint = Paint()
        ..color = AppColors.primary600
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;
      canvas.drawCircle(center, radius, ringPaint);

      final Paint checkPaint = Paint()
        ..color = AppColors.primary600
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width <= 24 ? 2.2 : 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final Path checkPath = Path()
        ..moveTo(size.width * 0.28, size.height * 0.52)
        ..lineTo(size.width * 0.44, size.height * 0.67)
        ..lineTo(size.width * 0.72, size.height * 0.35);
      canvas.drawPath(checkPath, checkPaint);
      return;
    }

    final Paint trackPaint = Paint()
      ..color = AppColors.grey400
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0.001) {
      final Paint arcPaint = Paint()
        ..color = AppColors.primary600
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GrammarGroupProgressPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isComplete != isComplete;
}

class _GrammarGroupTopicBox extends StatelessWidget {
  const _GrammarGroupTopicBox({
    required this.metrics,
    required this.topic,
    required this.showCefrBadge,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  final _GrammarTreeMetrics metrics;
  final GrammarTreeNode topic;
  final bool showCefrBadge;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double topPad = isFirst ? 5.0 : 3.5;
    final double bottomPad = isLast ? 13.0 : 3.5;
    final BorderRadius bottomRadius = isLast
        ? const BorderRadius.vertical(bottom: Radius.circular(18))
        : BorderRadius.zero;
    const BorderSide borderSide = BorderSide(color: _kExpandedCardBorder);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.grey5,
        borderRadius: bottomRadius,
        border: Border(
          left: borderSide,
          right: borderSide,
          bottom: isLast ? borderSide : BorderSide.none,
        ),
      ),
      child: CustomPaint(
        painter: _TreeBranchPainter(
          spineX: metrics.spineX,
          indentX: metrics.treeIndent,
          topPad: topPad,
          bottomPad: bottomPad,
          isLast: isLast,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            metrics.treeIndent,
            topPad,
            metrics.treeRight,
            bottomPad,
          ),
          child: _GrammarLeafTile(
            metrics: metrics,
            topic: topic,
            showCefrBadge: showCefrBadge,
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}

class _GrammarLeafTile extends StatelessWidget {
  const _GrammarLeafTile({
    required this.metrics,
    required this.topic,
    required this.showCefrBadge,
    required this.onTap,
  });

  final _GrammarTreeMetrics metrics;
  final GrammarTreeNode topic;
  final bool showCefrBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String? status = topic.learnerStatus;
    final bool isDone = status == 'COMPLETED';
    final bool isInProgress = status == 'IN_PROGRESS';
    final bool isLocked = status == 'LOCKED';

    final (
      Color bgColor,
      Color borderColor,
      Color lvlBg,
      Color lvlFg,
    ) = switch (status) {
      'COMPLETED' => (
        const Color(0xFFFAFDFB),
        const Color(0xFFD7E7DD),
        AppColors.primary25,
        AppColors.primary700,
      ),
      'IN_PROGRESS' => (
        AppColors.warning0,
        AppColors.warning25,
        AppColors.warning25,
        const Color(0xFF8A520F),
      ),
      'LOCKED' => (
        AppColors.grey50,
        AppColors.grey300,
        AppColors.grey200,
        AppColors.grey800,
      ),
      _ => (
        const Color(0xFFEEF5FF),
        const Color(0xFFC8DBFA),
        const Color(0xFFDBE9FF),
        const Color(0xFF315A8A),
      ),
    };

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        key: ValueKey<String>('grammar-topic-${topic.code}'),
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: EdgeInsets.symmetric(
            horizontal: metrics.leafPadX,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: <Widget>[
              if (showCefrBadge) ...<Widget>[
                Container(
                  constraints: BoxConstraints(
                    minWidth: metrics.leafLvlWidth,
                    minHeight: metrics.leafLvlHeight,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: lvlBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    topic.cefrLevel,
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontFamilyFallback: AppTextStyles.fontFallback,
                      fontSize: metrics.leafLvlFontSize,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      color: lvlFg,
                    ),
                  ),
                ),
                SizedBox(width: metrics.leafGap),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      topic.titleVi,
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontFamilyFallback: AppTextStyles.fontFallback,
                        fontSize: metrics.leafTitleSize,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                        color: isLocked ? AppColors.grey800 : AppColors.grey900,
                      ),
                    ),
                    if (isInProgress) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        'Đang học',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontFamilyFallback: AppTextStyles.fontFallback,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                          color: lvlFg,
                        ),
                      ),
                    ] else if (isLocked) ...<Widget>[
                      const SizedBox(height: 2),
                      const Text(
                        'Cần học trước',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontFamilyFallback: AppTextStyles.fontFallback,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          height: 1.2,
                          color: AppColors.grey800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: metrics.leafGap),
              if (isDone)
                Semantics(
                  label: 'Đã xong',
                  child: Container(
                    width: metrics.leafIndSize,
                    height: metrics.leafIndSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary600,
                        width: 1.8,
                      ),
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: metrics.compact ? 11 : 13,
                      color: AppColors.primary600,
                    ),
                  ),
                )
              else if (isLocked)
                Semantics(
                  label: 'Cần học trước',
                  child: SizedBox(
                    width: metrics.leafIndSize,
                    height: metrics.leafIndSize,
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: metrics.compact ? 13 : 15,
                      color: AppColors.grey700,
                    ),
                  ),
                )
              else
                SizedBox(
                  width: metrics.leafIndSize,
                  height: metrics.leafIndSize,
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: metrics.compact ? 16 : 18,
                    color: lvlFg,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TreeStemPainter extends CustomPainter {
  const _TreeStemPainter({required this.spineX, required this.startY});

  final double spineX;
  final double startY;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.height <= startY) return;
    final Paint paint = Paint()
      ..color = _kTreeLineColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;
    canvas.drawLine(Offset(spineX, startY), Offset(spineX, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant _TreeStemPainter oldDelegate) =>
      oldDelegate.spineX != spineX || oldDelegate.startY != startY;
}

class _TreeBranchPainter extends CustomPainter {
  const _TreeBranchPainter({
    required this.spineX,
    required this.indentX,
    required this.topPad,
    required this.bottomPad,
    required this.isLast,
  });

  final double spineX;
  final double indentX;
  final double topPad;
  final double bottomPad;
  final bool isLast;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = _kTreeLineColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;

    final double centerY = topPad + (size.height - topPad - bottomPad) / 2;
    const double radius = 7.0;

    final Path branch = Path()
      ..moveTo(spineX, 0)
      ..lineTo(spineX, centerY - radius)
      ..quadraticBezierTo(spineX, centerY, spineX + radius, centerY)
      ..lineTo(indentX, centerY);
    canvas.drawPath(branch, paint);

    if (!isLast) {
      canvas.drawLine(Offset(spineX, 0), Offset(spineX, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TreeBranchPainter oldDelegate) =>
      oldDelegate.spineX != spineX ||
      oldDelegate.indentX != indentX ||
      oldDelegate.topPad != topPad ||
      oldDelegate.bottomPad != bottomPad ||
      oldDelegate.isLast != isLast;
}

class GrammarRoadSection extends StatelessWidget {
  const GrammarRoadSection({
    super.key,
    required this.grammarController,
    this.learningController,
    this.placementCefr,
    this.showPreviousLevels = false,
    this.onTogglePreviousLevels,
    this.asSliver = false,
    this.externalSearchOpen,
  });

  final GrammarController grammarController;
  final LearningController? learningController;
  final String? placementCefr;
  final bool showPreviousLevels;
  final VoidCallback? onTogglePreviousLevels;
  final bool asSliver;
  final ValueNotifier<bool>? externalSearchOpen;

  @override
  Widget build(BuildContext context) {
    return GrammarCatalogueView(
      controller: grammarController,
      learningController: learningController,
      placementCefr: placementCefr,
      showPreviousLevels: showPreviousLevels,
      onTogglePreviousLevels: onTogglePreviousLevels,
      asSliver: asSliver,
      externalSearchOpen: externalSearchOpen,
    );
  }
}
