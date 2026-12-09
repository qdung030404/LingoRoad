part of 'learning_goals_edit_page.dart';

extension _LearningGoalsEditSections on _LearningGoalsEditDialogState {
  Widget _buildCefrSelector() {
    final levels = _cefrOptions;
    return NotchedStepSlider<String>(
      sliderKey: const Key('goalsCefrSlider'),
      stops: levels,
      value: _draftCefr,
      enabled: !_saving,
      itemKeyBuilder: (lvl) => ValueKey('cefr-chip-$lvl'),
      labelBuilder: (lvl) => lvl,
      semanticLabelBuilder: (lvl) => cefrLabelWithDescriptor(lvl, context.l10n),
      onChanged: (lvl) => _updateState(() {
        _draftCefr = lvl;
        _saveError = null;
      }),
    );
  }

  Widget _buildMinutesSelector() {
    final options = _minuteOptions;
    return NotchedStepSlider<int>(
      sliderKey: const Key('goalsMinutesSlider'),
      stops: options,
      value: _draftMinutes,
      enabled: !_saving,
      itemKeyBuilder: (minutes) => ValueKey('minutes-chip-$minutes'),
      labelBuilder: shortDurationStopLabel,
      semanticLabelBuilder: (minutes) => context.tr(
        'profile.goals.dailyDurationSemantic',
        args: {'duration': formatDailyDurationLabel(minutes)},
      ),
      onChanged: (minutes) => _updateState(() {
        _draftMinutes = minutes;
        _saveError = null;
      }),
    );
  }

  Widget _buildPreferredKindsGrid(BoxConstraints constraints) {
    const kinds = allPreferredLearningKinds;
    final twoCols = constraints.maxWidth >= 290;

    void toggleKind(String kind) {
      _updateState(() {
        if (_draftKinds.contains(kind)) {
          _draftKinds.remove(kind);
        } else {
          _draftKinds.add(kind);
        }
        _saveError = null;
      });
    }

    int? rankOf(String kind) {
      final idx = _draftKinds.indexOf(kind);
      return idx >= 0 ? idx + 1 : null;
    }

    if (!twoCols) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < kinds.length; i++) ...[
            if (i > 0) AppSpacing.gapH8,
            _SkillKindCard(
              key: ValueKey('kind-chip-${kinds[i]}'),
              kind: kinds[i],
              glyph: learningKindGlyph(kinds[i]),
              label: learningKindLabelVi(kinds[i], context.l10n),
              rank: rankOf(kinds[i]),
              onTap: _saving ? null : () => toggleKind(kinds[i]),
            ),
          ],
        ],
      );
    }

    final rows = <Widget>[];
    for (var i = 0; i < kinds.length; i += 2) {
      final left = kinds[i];
      final right = i + 1 < kinds.length ? kinds[i + 1] : null;
      if (rows.isNotEmpty) rows.add(AppSpacing.gapH8);
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _SkillKindCard(
                  key: ValueKey('kind-chip-$left'),
                  kind: left,
                  glyph: learningKindGlyph(left),
                  label: learningKindLabelVi(left, context.l10n),
                  rank: rankOf(left),
                  onTap: _saving ? null : () => toggleKind(left),
                ),
              ),
              AppSpacing.gapW8,
              Expanded(
                child: right == null
                    ? const SizedBox.shrink()
                    : _SkillKindCard(
                        key: ValueKey('kind-chip-$right'),
                        kind: right,
                        glyph: learningKindGlyph(right),
                        label: learningKindLabelVi(right, context.l10n),
                        rank: rankOf(right),
                        onTap: _saving ? null : () => toggleKind(right),
                      ),
              ),
            ],
          ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }

  Widget _buildDialogContent(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = math.max(16.0, MediaQuery.paddingOf(context).bottom + 12);

    return PopScope<bool>(
      canPop: !_isDirty && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBackPressed();
      },
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: screenHeight * 0.9,
          ),
          child: Material(
            key: const Key('learningGoalsEditDialog'),
            color: ProfilePalette.paper,
            borderRadius: AppRadius.bottomSheetRadius,
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Drag handle indicator
                Center(
                  child: Container(
                    margin: AppSpacing.only(
                      top: AppSpacing.s10,
                      bottom: AppSpacing.xs,
                    ),
                    width: 40,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: AppColors.grey200,
                      borderRadius: AppRadius.pill,
                    ),
                  ),
                ),
                // Header
                Padding(
                  padding: AppSpacing.fromLTRB(
                    AppSpacing.s20,
                    AppSpacing.s6,
                    AppSpacing.s10,
                    AppSpacing.s14,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                context.tr('profile.goals.editTitle'),
                                style: designHeading(22, color: ProfilePalette.ink)
                                    .copyWith(
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.4,
                                    ),
                              ),
                            ),
                            AppSpacing.gapH4,
                            Text(
                              context.tr('profile.goals.editSubtitle'),
                              style: designText(
                                AppTextSizes.base,
                                color: ProfilePalette.muted,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppSpacing.gapW8,
                      IconButton(
                        key: const Key('goalsBackButton'),
                        tooltip: context.tr('profile.goals.closeTooltip'),
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        padding: AppSpacing.zero,
                        onPressed: _saving ? null : _handleBackPressed,
                        icon: Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: AppColors.grey50,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const ConceptSvgIcon(
                            ConceptGlyph.close,
                            size: 18,
                            color: ProfilePalette.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, thickness: 1, color: ProfilePalette.line),
                // Scrollable form body
                Flexible(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: AppSpacing.fromLTRB(
                      AppSpacing.s20,
                      AppSpacing.md,
                      AppSpacing.s20,
                      AppSpacing.s18,
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_saveError != null) ...[
                            _GoalsErrorBanner(message: _saveError!),
                            AppSpacing.gapH14,
                          ],
                          if (_conflict != null) ...[
                            _ConflictResolutionCard(
                              conflict: _conflict!,
                              onUseServer: _saving
                                  ? null
                                  : () => _applyServerVersion(_conflict!),
                            ),
                            AppSpacing.gapH14,
                          ],
                          Text(
                            context.tr('profile.goals.purposeSection'),
                            style: designHeading(
                              16.5,
                              color: ProfilePalette.ink,
                            ),
                          ),
                          AppSpacing.gapH10,
                          _buildPurposeGrid(constraints),
                          AppSpacing.gapH20,
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  context.tr('profile.goals.targetLevelSection'),
                                  style: designHeading(
                                    16.5,
                                    color: ProfilePalette.ink,
                                  ),
                                ),
                              ),
                              AppSpacing.gapW8,
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: constraints.maxWidth * 0.52,
                                ),
                                child: Container(
                                  padding: AppSpacing.symmetric(
                                    horizontal: AppSpacing.s11,
                                    vertical: AppSpacing.s5,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary25,
                                    borderRadius: AppRadius.tagRadius,
                                    border: AppBorders.primarySoft,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      cefrLabelWithDescriptor(
                                        _draftCefr,
                                        context.l10n,
                                      ),
                                      key: const Key('goalsCefrBadgeValue'),
                                      style: designText(
                                        AppTextSizes.md,
                                        weight: FontWeight.w700,
                                        color: ProfilePalette.accent,
                                        height: 1.2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          AppSpacing.gapH10,
                          _buildCefrSelector(),
                          AppSpacing.gapH20,
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  context.tr(
                                    'profile.goals.dailyDurationSection',
                                  ),
                                  style: designHeading(
                                    16.5,
                                    color: ProfilePalette.ink,
                                  ),
                                ),
                              ),
                              AppSpacing.gapW8,
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: constraints.maxWidth * 0.54,
                                ),
                                child: Container(
                                  padding: AppSpacing.symmetric(
                                    horizontal: AppSpacing.s11,
                                    vertical: AppSpacing.s5,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary25,
                                    borderRadius: AppRadius.tagRadius,
                                    border: AppBorders.primarySoft,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      formatDailyDurationLabel(_draftMinutes),
                                      key: const Key('goalsMinutesBadgeValue'),
                                      style:
                                          designText(
                                            AppTextSizes.md,
                                            weight: FontWeight.w700,
                                            color: ProfilePalette.accent,
                                            height: 1.2,
                                          ).copyWith(
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          AppSpacing.gapH10,
                          _buildMinutesSelector(),
                          AppSpacing.gapH20,
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  context.tr(
                                    'profile.goals.preferredKindsSection',
                                  ),
                                  style: designHeading(
                                    16.5,
                                    color: ProfilePalette.ink,
                                  ),
                                ),
                              ),
                              AppSpacing.gapW8,
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    context.tr(
                                      'profile.goals.selectedRatio',
                                      args: {
                                        'count': _draftKinds.length,
                                        'total':
                                            allPreferredLearningKinds.length,
                                      },
                                    ),
                                    style:
                                        designText(
                                          AppTextSizes.md,
                                          weight: FontWeight.w600,
                                          color: ProfilePalette.muted,
                                        ).copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                  if (_draftKinds.isNotEmpty) ...[
                                    AppSpacing.gapW10,
                                    InkWell(
                                      key: const Key('goalsResetKindOrder'),
                                      onTap: _saving
                                          ? null
                                          : () => _updateState(() {
                                              _draftKinds.clear();
                                              _saveError = null;
                                            }),
                                      borderRadius: AppRadius.tagRadius,
                                      child: Padding(
                                        padding: AppSpacing.symmetric(
                                          horizontal: AppSpacing.xs,
                                          vertical: AppSpacing.xxs,
                                        ),
                                        child: Text(
                                          context.tr('profile.goals.resetOrder'),
                                          style: designText(
                                            AppTextSizes.md,
                                            weight: FontWeight.w700,
                                            color: ProfilePalette.accent,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                          AppSpacing.gapH10,
                          _buildPreferredKindsGrid(constraints),
                        ],
                      ),
                    ),
                  ),
                ),
                // Pinned footer action
                Container(
                  padding: AppSpacing.fromLTRB(
                    AppSpacing.s20,
                    AppSpacing.s12,
                    AppSpacing.s20,
                    bottomInset,
                  ),
                  decoration: BoxDecoration(
                    color: ProfilePalette.paper,
                    border: Border(top: AppBorders.side(ProfilePalette.line)),
                  ),
                  child: _buildSaveAction(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
