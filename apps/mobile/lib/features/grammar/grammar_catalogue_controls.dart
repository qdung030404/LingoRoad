part of 'grammar_catalogue_view.dart';

extension _GrammarCatalogueControls on _GrammarCatalogueViewState {
  Widget _buildFilterRow(GrammarController ctrl) {
    final bool compact = MediaQuery.sizeOf(context).width < 360;
    final bool selected = ctrl.selectedCefr != null;
    final Color fg = selected ? AppColors.grey0 : AppColors.grey900;
    final String buttonLabel = selected
        ? context.tr(
            'grammar.controls.levelLabel',
            args: <String, Object?>{'level': ctrl.selectedCefr},
          )
        : _hidingPreviousLevels
        ? context.tr(
            'grammar.controls.levelRangeLabel',
            args: <String, Object?>{'level': widget.placementCefr},
          )
        : context.tr('grammar.controls.all');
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
                  borderRadius: AppRadius.smRadius,
                ),
                child: Material(
                  type: MaterialType.transparency,
                  borderRadius: AppRadius.smRadius,
                  child: InkWell(
                    key: const ValueKey<String>('grammar-cefr-dropdown'),
                    borderRadius: AppRadius.smRadius,
                    onTap: _toggleMenu,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.smRadius,
                        border: AppBorders.solid(
                          selected ? AppColors.primary700 : AppColors.grey200,
                        ),
                      ),
                      child: Padding(
                        padding: AppSpacing.symmetric(
                          horizontal: compact ? AppSpacing.s11 : AppSpacing.s13,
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
                                  AppSpacing.gapW7,
                                  Flexible(
                                    child: _FilterFadeGlideText(
                                      text: buttonLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.custom(
                                        size: compact
                                            ? AppTextSizes.smPlus
                                            : AppTextSizes.md,
                                        weight: FontWeight.w600,
                                        height: 1.15,
                                        color: resolvedFg,
                                      ),
                                    ),
                                  ),
                                  AppSpacing.gapW6,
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
              borderRadius: AppRadius.smRadius,
            ),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: AppRadius.smRadius,
              child: InkWell(
                key: const ValueKey<String>('grammar-search-toggle'),
                borderRadius: AppRadius.smRadius,
                onTap: () => _toggleSearch(ctrl),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.smRadius,
                    border: AppBorders.solid(
                      _showSearch ? AppColors.primary700 : AppColors.primary100,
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
        ? context.tr(
            'grammar.controls.levelRangeDefault',
            args: <String, Object?>{'level': widget.placementCefr},
          )
        : context.tr('grammar.controls.all');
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
        shadowColor: AppColors.grey900Alpha16,
        color: AppColors.grey0,
        borderRadius: AppRadius.mdRadius,
        child: Container(
          constraints: const BoxConstraints(
            minWidth: 236,
            maxWidth: 272,
            maxHeight: 400,
          ),
          padding: AppSpacing.all6,
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdRadius,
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
                    label: context.tr(
                      'grammar.controls.levelLabel',
                      args: <String, Object?>{'level': lvl},
                    ),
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
                    color: AppColors.mint35,
                    borderRadius: AppRadius.controlSmRadius,
                    child: InkWell(
                      key: const Key('grammarTogglePreviousLevels'),
                      borderRadius: AppRadius.controlSmRadius,
                      onTap: widget.onTogglePreviousLevels,
                      child: Padding(
                        padding: AppSpacing.symmetric(
                          horizontal: AppSpacing.s10,
                          vertical: AppSpacing.s9,
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                context.tr(
                                  widget.showPreviousLevels
                                      ? 'grammar.controls.hideRange'
                                      : 'grammar.controls.showRange',
                                  args: <String, Object?>{
                                    'range': _previousRangeLabel(),
                                    'count': prevCount,
                                  },
                                ),
                                style: AppTextStyles.custom(
                                  size: AppTextSizes.mdSm,
                                  weight: FontWeight.w600,
                                  color: AppColors.primary800,
                                ),
                              ),
                            ),
                            AppSpacing.gapW8,
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 34,
                            height: 20,
                            padding: AppSpacing.all2,
                            decoration: BoxDecoration(
                              color: widget.showPreviousLevels
                                  ? AppColors.primary600
                                  : AppColors.slate175,
                              borderRadius: AppRadius.buttonRadius,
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
        : AppRadius.cardSm;
    return TextField(
      key: const ValueKey<String>('grammar-search-input'),
      controller: _searchTextController,
      focusNode: _searchFocusNode,
      onChanged: (String value) => ctrl.setSearchQuery(value, debounce: true),
      style: AppTextStyles.body.copyWith(fontSize: 13.5),
      decoration: InputDecoration(
        hintText: context.tr('grammar.controls.searchHint'),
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
          borderSide: AppBorders.outlineSide,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: AppBorders.outlineSide,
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
        context.tr(
          'grammar.controls.hidingRange',
          args: <String, Object?>{'range': _previousRangeLabel()},
        ),
        style: AppTextStyles.custom(
          size: AppTextSizes.sm,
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
          Text(
            context.tr('grammar.controls.emptyFilterTitle'),
            style: AppTextStyles.bodyStrong,
            textAlign: TextAlign.center,
          ),
          AppSpacing.gapXs,
          Text(
            context.tr('grammar.controls.emptyFilterSubtitle'),
            style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
            textAlign: TextAlign.center,
          ),
          AppSpacing.gapMd,
          CustomAppButton(
            key: const ValueKey<String>('grammar-reset-filters'),
            text: context.tr('grammar.controls.resetFilters'),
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

}
