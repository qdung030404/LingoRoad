part of 'grammar_catalogue_view.dart';

extension _GrammarCatalogueControls on _GrammarCatalogueViewState {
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
                    color: _showSearch ? AppColors.grey0 : AppColors.primary800,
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
          color: AppColors.grey500,
          size: 18,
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
          horizontal: AppSpacing.sm,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.grey200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.grey200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary500),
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

}
