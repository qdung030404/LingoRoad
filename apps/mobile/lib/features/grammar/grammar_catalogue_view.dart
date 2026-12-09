import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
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

part 'grammar_catalogue_controls.dart';
part 'grammar_catalogue_filters.dart';
part 'grammar_catalogue_tree.dart';


const Color _kTreeLineColor = AppColors.slate155;
const Color _kExpandedCardBorder = AppColors.slate165;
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
          padding: AppSpacing.only(top: topGap),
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
          AppSpacing.gapH10,
          _buildResultBar(groups.length, filteredLeafCount),
        ],
        AppSpacing.gapH12,
      ],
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
                Text(
                  context.tr('grammar.catalogue.emptyData'),
                  style: AppTextStyles.body,
                  textAlign: TextAlign.center,
                ),
                AppSpacing.gapMd,
                CustomAppButton(
                  text: context.tr('grammar.catalogue.reload'),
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
                  padding: AppSpacing.zero,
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

