import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../learning/learning_widgets.dart';
import '../learning/writing_chrome_widgets.dart';
import 'conversation_preparation.dart';
import 'speaking_controller.dart';
import 'speaking_repository.dart';
import 'voice_conversation_page.dart';
import 'voice_conversations_page.dart';

const List<String> kRoleplayCefrLevels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

String roleplayCartoonAsset(String code, {String? iconKey}) {
  final normalizedIcon = iconKey?.trim().toLowerCase();
  if (normalizedIcon != null && normalizedIcon.isNotEmpty) {
    return switch (normalizedIcon) {
      'friend' => 'assets/illustrations/roleplay-friend.png',
      'burger' => 'assets/illustrations/roleplay-burger.png',
      'sneaker' => 'assets/illustrations/roleplay-sneaker.png',
      'cafe' => 'assets/illustrations/roleplay-cafe.png',
      'class' => 'assets/illustrations/roleplay-class.png',
      'birthday' => 'assets/illustrations/roleplay-birthday.png',
      'hotel' => 'assets/illustrations/roleplay-hotel.png',
      'clinic' => 'assets/illustrations/roleplay-clinic.png',
      'interview' => 'assets/illustrations/roleplay-interview.png',
      'flight' => 'assets/illustrations/roleplay-flight.png',
      'pitch' => 'assets/illustrations/roleplay-pitch.png',
      'negotiation' => 'assets/illustrations/roleplay-negotiation.png',
      'custom' => 'assets/illustrations/roleplay-custom.png',
      _ => 'assets/illustrations/roleplay-custom.png',
    };
  }
  if (code.startsWith('roleplay-custom-')) {
    return 'assets/illustrations/roleplay-custom.png';
  }
  return switch (code) {
    'roleplay-1' => 'assets/illustrations/roleplay-friend.png',
    'roleplay-2' => 'assets/illustrations/roleplay-burger.png',
    'roleplay-3' => 'assets/illustrations/roleplay-sneaker.png',
    'roleplay-4' => 'assets/illustrations/roleplay-cafe.png',
    'roleplay-5' => 'assets/illustrations/roleplay-class.png',
    'roleplay-6' => 'assets/illustrations/roleplay-birthday.png',
    'roleplay-7' => 'assets/illustrations/roleplay-hotel.png',
    'roleplay-8' => 'assets/illustrations/roleplay-clinic.png',
    'roleplay-9' => 'assets/illustrations/roleplay-interview.png',
    'roleplay-10' => 'assets/illustrations/roleplay-flight.png',
    'roleplay-11' => 'assets/illustrations/roleplay-pitch.png',
    'roleplay-12' => 'assets/illustrations/roleplay-negotiation.png',
    _ => 'assets/illustrations/roleplay-friend.png',
  };
}

class RoleplayCataloguePage extends StatefulWidget {
  const RoleplayCataloguePage({super.key, required this.controller});

  final SpeakingController controller;

  @override
  State<RoleplayCataloguePage> createState() => _RoleplayCataloguePageState();
}

class _RoleplayCataloguePageState extends State<RoleplayCataloguePage> {
  final ScrollController _scrollController = ScrollController();
  bool _scrolled = false;
  String? _selectedFilter;
  late Future<Json> scenarios;

  SpeakingRepository get repository => widget.controller.repository;

  Future<Json> loadScenarios() => repository.roleplayScenarios().catchError(
    (Object _) => <String, dynamic>{'loadError': true},
  );

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    scenarios = loadScenarios();
  }

  void _onScroll() {
    final next = _scrollController.hasClients && _scrollController.offset > 68;
    if (mounted && next != _scrolled) {
      setState(() => _scrolled = next);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void reload() {
    final next = loadScenarios();
    setState(() {
      scenarios = next;
    });
  }

  Future<void> openHistory() async {
    if (!widget.controller.active) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'VoiceConversationsPage'),
        builder: (_) => VoiceConversationsPage(
          controller: widget.controller,
          historyOnly: true,
          kind: 'ROLEPLAY',
          historyTitle: 'Lịch sử nhập vai',
        ),
      ),
    );
    if (mounted && widget.controller.active) reload();
  }

  Future<void> openScenario(Json item) async {
    if (!widget.controller.active) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'RoleplayBriefingPage'),
        builder: (_) => RoleplayBriefingPage(
          controller: widget.controller,
          scenarioSummary: item,
        ),
      ),
    );
    if (mounted && widget.controller.active) reload();
  }

  Future<void> openCustomCreator() async {
    if (!widget.controller.active) return;
    final created = await showCustomRoleplayCreatorSheet(
      context,
      controller: widget.controller,
    );
    if (!mounted || !widget.controller.active || created == null) return;
    reload();
    await openScenario(created);
  }

  Future<void> confirmDeleteCustom(Json item) async {
    if (!widget.controller.active) return;
    final id = item['id']?.toString();
    if (id == null || id.isEmpty) return;
    final title = item['title']?.toString() ?? 'tình huống này';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa tình huống tự tạo?'),
        content: Text('Bạn có muốn xóa tình huống "$title" khỏi danh sách không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Xóa',
              style: TextStyle(color: AppColors.error200),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || !widget.controller.active) return;
    try {
      await repository.deleteCustomRoleplay(id);
      if (mounted) reload();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ApiFailure
                  ? error.message
                  : 'Chưa xóa được tình huống. Hãy thử lại.',
            ),
          ),
        );
      }
    }
  }

  Widget _buildFilterChip({
    required Key chipKey,
    required String label,
    required int count,
    required bool selected,
    required VoidCallback onTap,
  }) => Material(
    color: selected ? AppColors.primary700 : AppColors.grey0,
    shape: RoundedRectangleBorder(
      borderRadius: AppRadius.pill,
      side: BorderSide(
        color: selected ? AppColors.primary700 : AppColors.grey200,
      ),
    ),
    child: InkWell(
      key: chipKey,
      borderRadius: AppRadius.pill,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: designText(
                13,
                weight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? Colors.white : AppColors.grey800,
              ),
            ),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.22)
                    : AppColors.grey50,
                borderRadius: AppRadius.pill,
              ),
              child: Text(
                '$count',
                style: designText(
                  11.5,
                  weight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.grey700,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildScenarioBody() => FutureBuilder<Json>(
    future: scenarios,
    builder: (context, snapshot) {
      if (!widget.controller.active) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: Text('Phiên đăng nhập đã thay đổi.')),
        );
      }
      if (snapshot.connectionState != ConnectionState.done) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 64),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.primary600),
          ),
        );
      }
      final data = snapshot.data;
      if (data == null || data['loadError'] == true) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
          child: FigmaCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Chưa tải được danh sách tình huống nhập vai.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                TextButton(onPressed: reload, child: const Text('Thử lại')),
              ],
            ),
          ),
        );
      }
      final allItems = speakingItems(data['items']);
      final customCount = allItems
          .where((item) => item['isCustom'] == true)
          .length;
      final countsByLevel = <String, int>{
        for (final lvl in kRoleplayCefrLevels)
          lvl: allItems
              .where(
                (item) =>
                    (item['cefrLevel']?.toString().toUpperCase() ?? 'A1') ==
                    lvl,
              )
              .length,
      };
      final effectiveFilter =
          (_selectedFilter == 'CUSTOM' && customCount == 0)
          ? null
          : _selectedFilter;
      final items = switch (effectiveFilter) {
        null => allItems,
        'CUSTOM' =>
          allItems.where((item) => item['isCustom'] == true).toList(),
        final lvl =>
          allItems
              .where(
                (item) =>
                    (item['cefrLevel']?.toString().toUpperCase() ?? 'A1') ==
                    lvl,
              )
              .toList(),
      };

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CustomRoleplayPromoCard(onTap: openCustomCreator),
          const SizedBox(height: 12),
          if (allItems.isNotEmpty) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Row(
                children: [
                  _buildFilterChip(
                    chipKey: const ValueKey('roleplay-filter-ALL'),
                    label: 'Tất cả',
                    count: allItems.length,
                    selected: effectiveFilter == null,
                    onTap: () => setState(() => _selectedFilter = null),
                  ),
                  if (customCount > 0) ...[
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      chipKey: const ValueKey('roleplay-filter-CUSTOM'),
                      label: 'Tự tạo',
                      count: customCount,
                      selected: effectiveFilter == 'CUSTOM',
                      onTap: () => setState(
                        () => _selectedFilter =
                            effectiveFilter == 'CUSTOM' ? null : 'CUSTOM',
                      ),
                    ),
                  ],
                  for (final lvl in kRoleplayCefrLevels)
                    if ((countsByLevel[lvl] ?? 0) > 0) ...[
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        chipKey: ValueKey('roleplay-filter-$lvl'),
                        label: lvl,
                        count: countsByLevel[lvl]!,
                        selected: effectiveFilter == lvl,
                        onTap: () => setState(
                          () => _selectedFilter =
                              effectiveFilter == lvl ? null : lvl,
                        ),
                      ),
                    ],
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (data['enabled'] != true) ...[
            FigmaCard(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Nhập vai AI đang tạm dừng. Bạn vẫn xem được chi tiết tình huống, học liệu và lịch sử.',
                style: designText(13.5, color: AppColors.grey800),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (items.isEmpty)
            FigmaCard(
              padding: const EdgeInsets.all(20),
              child: learningBody(
                effectiveFilter == null
                    ? 'Chưa có tình huống nhập vai được xuất bản.'
                    : 'Chưa có tình huống nào ở bộ lọc này.',
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final singleColumn = constraints.maxWidth < 260;
                final compact = constraints.maxWidth < 340;
                if (singleColumn) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        _RoleplayGridCard(
                          item: items[i],
                          compact: true,
                          onTap: () => openScenario(items[i]),
                          onDelete: items[i]['isCustom'] == true
                              ? () => confirmDeleteCustom(items[i])
                              : null,
                        ),
                      ],
                    ],
                  );
                }
                final rows = <Widget>[];
                for (var i = 0; i < items.length; i += 2) {
                  final left = items[i];
                  final right = i + 1 < items.length ? items[i + 1] : null;
                  if (rows.isNotEmpty) {
                    rows.add(const SizedBox(height: 12));
                  }
                  rows.add(
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _RoleplayGridCard(
                              item: left,
                              compact: compact,
                              onTap: () => openScenario(left),
                              onDelete: left['isCustom'] == true
                                  ? () => confirmDeleteCustom(left)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: right != null
                                ? _RoleplayGridCard(
                                    item: right,
                                    compact: compact,
                                    onTap: () => openScenario(right),
                                    onDelete: right['isCustom'] == true
                                        ? () => confirmDeleteCustom(right)
                                        : null,
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: rows,
                );
              },
            ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return AiTutorScreenPolicy(
      bottomClearance: 24,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: (_scrolled ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: AppColors.grey25,
            systemNavigationBarIconBrightness: Brightness.dark,
          ),
      child: Scaffold(
        backgroundColor: AppColors.grey25,
        body: Stack(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 350;
                return SingleChildScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Stage 1: Emerald Hero Header + Radial Glow + Centered Intro
                      Stack(
                        children: [
                          const Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFF102C1B),
                                    Color(0xFF184329),
                                    Color(0xFF205434),
                                    Color(0xFF245E3A),
                                  ],
                                  stops: [0.0, 0.38, 0.74, 1.0],
                                ),
                              ),
                            ),
                          ),
                          const Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  center: Alignment(0.64, -0.76),
                                  radius: 0.78,
                                  colors: [
                                    Color(0x36A6F0C0),
                                    Color(0x00A6F0C0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                62,
                                20,
                                22,
                              ),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 520,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 11,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0x29FFFFFF),
                                          borderRadius: AppRadius.pill,
                                          border: Border.all(
                                            color: const Color(0x52FFFFFF),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.theater_comedy_outlined,
                                              size: 14,
                                              color: Colors.white,
                                            ),
                                            const SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                'CHẾ ĐỘ NHẬP VAI AI',
                                                style: designText(
                                                  11,
                                                  weight: FontWeight.w700,
                                                  color: Colors.white,
                                                  height: 1.2,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        'Chọn tình huống để hóa thân',
                                        textAlign: TextAlign.center,
                                        style:
                                            designHeading(
                                              isNarrow ? 22 : 25,
                                              color: Colors.white,
                                              height: 1.25,
                                            ).copyWith(
                                              fontWeight: FontWeight.w700,
                                              shadows: const [
                                                Shadow(
                                                  color: Color(0x3D091A10),
                                                  blurRadius: 10,
                                                  offset: Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Trò chuyện tự nhiên theo bối cảnh đời thực và chinh phục 3 nhiệm vụ giao tiếp.',
                                        textAlign: TextAlign.center,
                                        style: designText(
                                          14.5,
                                          weight: FontWeight.w500,
                                          color: const Color(0xECFFFFFF),
                                          height: 1.45,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      // Stage 2: Seamless Emerald-to-Light Dissolve + Rounded Sheet Grid
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Positioned(
                            top: -1,
                            left: 0,
                            right: 0,
                            height: 190,
                            child: DecoratedBox(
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
                                  stops: [
                                    0.0,
                                    0.20,
                                    0.40,
                                    0.58,
                                    0.75,
                                    0.89,
                                    1.0,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 560),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  10,
                                  0,
                                  10,
                                  24 + bottomInset,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.grey25,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: _buildScenarioBody(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: PracticeOverlayTopBar(
                scrolled: _scrolled,
                topBarTitle: 'Nhập vai tình huống',
                scrolledTitle: 'Nhập vai tình huống',
                onBack: canPop ? () => Navigator.of(context).maybePop() : null,
                onOpenHistory: openHistory,
                historyButtonKey: const ValueKey('roleplay-history-button'),
                historyTooltip: 'Lịch sử nhập vai',
                disableAnimations: MediaQuery.disableAnimationsOf(context),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _CustomRoleplayPromoCard extends StatelessWidget {
  const _CustomRoleplayPromoCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.grey0, Color(0xFFF3FBF6)],
        ),
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.primary200, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary900.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.cardRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('roleplay-create-custom-card'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/illustrations/roleplay-custom.png',
                      width: 64,
                      height: 64,
                      fit: BoxFit.contain,
                      cacheWidth: 220,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary25,
                              borderRadius: AppRadius.pill,
                              border: Border.all(
                                color: AppColors.primary200.withValues(
                                  alpha: 0.85,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 12,
                                  color: AppColors.primary700,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'AI TỰ ĐỘNG THIẾT KẾ',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: designText(
                                      10.5,
                                      weight: FontWeight.w700,
                                      color: AppColors.primary700,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tự tạo tình huống riêng',
                            style: designHeading(17, height: 1.25).copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Nhập bối cảnh bất kỳ để AI tạo vai diễn, 3 nhiệm vụ & học liệu.',
                            style: designText(
                              13,
                              color: AppColors.grey700,
                              height: 1.38,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 46,
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey('roleplay-create-custom-cta'),
                    onPressed: onTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.grey900,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 17,
                          color: AppColors.primary300,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Tạo tình huống mới',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              14.5,
                              weight: FontWeight.w600,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 17,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ],
                    ),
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

class _RoleplayGridCard extends StatelessWidget {
  const _RoleplayGridCard({
    required this.item,
    required this.compact,
    required this.onTap,
    this.onDelete,
  });

  final Json item;
  final bool compact;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final code = item['code']?.toString() ?? '';
    final iconKey = item['iconKey']?.toString();
    final isCustom = item['isCustom'] == true || code.startsWith('roleplay-custom-');
    final title = item['title']?.toString() ?? item['text']?.toString() ?? '';
    final badgeLabel = item['badgeLabel']?.toString();
    final cefr = item['cefrLevel']?.toString() ?? 'A1';
    final total = (item['totalTasks'] as num?)?.toInt() ?? 3;
    final best = (item['bestCompletedTasks'] as num?)?.toInt() ?? 0;
    final attempts = (item['attemptCount'] as num?)?.toInt() ?? 0;
    final allDone = total > 0 && best >= total;
    final cartoonAsset = roleplayCartoonAsset(code, iconKey: iconKey);

    Widget statusBadge;
    if (attempts > 0 || best > 0) {
      statusBadge = Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: allDone ? AppColors.primary25 : AppColors.grey50,
          borderRadius: AppRadius.pill,
          border: Border.all(
            color: allDone ? AppColors.primary200 : AppColors.grey200,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: 14,
              color: allDone ? AppColors.primary600 : AppColors.grey700,
            ),
            const SizedBox(width: 4),
            Text(
              '$best/$total',
              maxLines: 1,
              softWrap: false,
              style: designText(
                12,
                weight: FontWeight.w700,
                color: allDone ? AppColors.primary700 : AppColors.grey800,
              ),
            ),
          ],
        ),
      );
    } else if (isCustom) {
      statusBadge = Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primary25,
          borderRadius: AppRadius.pill,
          border: Border.all(color: AppColors.primary200),
        ),
        child: Text(
          'TỰ TẠO · $cefr',
          maxLines: 1,
          softWrap: false,
          style: designText(
            11,
            weight: FontWeight.w700,
            color: AppColors.primary700,
          ),
        ),
      );
    } else if (badgeLabel != null && badgeLabel.isNotEmpty) {
      statusBadge = Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primary500,
          borderRadius: AppRadius.pill,
        ),
        child: Text(
          badgeLabel.toUpperCase(),
          maxLines: 1,
          softWrap: false,
          style: designText(11, weight: FontWeight.w700, color: Colors.white),
        ),
      );
    } else {
      statusBadge = Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.grey50,
          borderRadius: AppRadius.pill,
          border: Border.all(color: AppColors.grey200),
        ),
        child: Text(
          cefr,
          maxLines: 1,
          softWrap: false,
          style: designText(
            12,
            weight: FontWeight.w600,
            color: AppColors.grey800,
          ),
        ),
      );
    }

    final thumbSize = compact ? 64.0 : 76.0;
    return Container(
      constraints: BoxConstraints(minHeight: compact ? 156 : 172),
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardRadius,
        boxShadow: [
          BoxShadow(
            color: AppColors.grey900.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: AppColors.grey0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardRadius,
          side: BorderSide(
            color: allDone ? AppColors.primary200 : AppColors.grey100,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                button: true,
                child: InkWell(
                  key: ValueKey(
                    'roleplay-card-${code.isNotEmpty ? code : item['id']}',
                  ),
                  onTap: onTap,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 12 : 14,
                      compact ? 12 : 14,
                      compact ? 8 : 10,
                      compact ? 10 : 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(
                            right: onDelete != null ? 28 : 4,
                          ),
                          child: Text(
                            title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: designHeading(
                              compact ? 15 : 16,
                              color: AppColors.grey900,
                              height: 1.28,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Flexible(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: statusBadge,
                              ),
                            ),
                            Semantics(
                              image: true,
                              label: title,
                              child: Image.asset(
                                cartoonAsset,
                                width: thumbSize,
                                height: thumbSize,
                                fit: BoxFit.contain,
                                cacheWidth: 256,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (onDelete != null)
              Positioned(
                top: 6,
                right: 6,
                child: IconButton(
                  key: ValueKey('roleplay-delete-${item['id']}'),
                  tooltip: 'Xóa tình huống tự tạo',
                  constraints: const BoxConstraints.tightFor(
                    width: 30,
                    height: 30,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: onDelete,
                  icon: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: AppColors.grey50,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.grey200),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: AppColors.grey700,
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

/// Trang chuẩn bị Nhập vai đồng bộ 100% bố cục, thanh điều hướng tròn, nền
/// chuyển sắc xanh ngọc, khối hành động nổi và Học liệu thu gọn của
/// [ConversationPreparation] (giống trang Chủ đề luyện nói bình thường).
class RoleplayBriefingPage extends StatefulWidget {
  const RoleplayBriefingPage({
    super.key,
    required this.controller,
    required this.scenarioSummary,
  });

  final SpeakingController controller;
  final Json scenarioSummary;

  @override
  State<RoleplayBriefingPage> createState() => _RoleplayBriefingPageState();
}

class _RoleplayBriefingPageState extends State<RoleplayBriefingPage> {
  int _refreshEpoch = 0;

  void _refresh() {
    if (mounted && widget.controller.active) {
      setState(() => _refreshEpoch++);
    }
  }

  Future<void> _openHistory() async {
    if (!widget.controller.active) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'VoiceConversationsPage'),
        builder: (_) => VoiceConversationsPage(
          controller: widget.controller,
          historyOnly: true,
          kind: 'ROLEPLAY',
          historyTitle: 'Lịch sử nhập vai',
        ),
      ),
    );
    _refresh();
  }

  Future<void> _startRoleplay(Json data) async {
    if (!widget.controller.active) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'VoiceConversationPage'),
        builder: (_) => VoiceConversationPage(
          controller: widget.controller,
          topic: data,
          skipPreparation: true,
        ),
      ),
    );
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final topicId = widget.scenarioSummary['id'] as String;
    final code = widget.scenarioSummary['code']?.toString() ?? '';
    final iconKey = widget.scenarioSummary['iconKey']?.toString();
    final isCustom =
        widget.scenarioSummary['isCustom'] == true ||
        code.startsWith('roleplay-custom-');
    final cefr = widget.scenarioSummary['cefrLevel']?.toString() ?? 'A1';
    return AiTutorScreenPolicy(
      bottomClearance: 120,
      child: ConversationPreparation(
        key: ValueKey('roleplay-prep-$topicId-$_refreshEpoch'),
      controller: widget.controller,
      topicId: topicId,
      pageTitleOverride: 'Nhập vai tình huống',
      heroBadgeLabel: isCustom
          ? 'TÌNH HUỐNG TỰ TẠO · $cefr'
          : 'TÌNH HUỐNG NHẬP VAI · $cefr',
      heroCartoonAsset: roleplayCartoonAsset(code, iconKey: iconKey),
      loadTopic: () => widget.controller.repository.roleplayScenario(topicId),
      onOpenHistory: _openHistory,
      historyButtonKey: const ValueKey('roleplay-briefing-history-button'),
      historyTooltip: 'Lịch sử nhập vai',
      activities: (data) => _RoleplayActivitiesCard(data: data),
      bottomBarBuilder: (data) => _RoleplayBottomActionSheet(
        controller: widget.controller,
        data: data,
        onStart: () => _startRoleplay(data),
      ),
      ),
    );
  }
}

class _RoleplayActivitiesCard extends StatelessWidget {
  const _RoleplayActivitiesCard({required this.data});

  final Json data;

  @override
  Widget build(BuildContext context) {
    final prep = Map<String, dynamic>.from(
      data['preparation'] as Map? ?? const {},
    );
    final rp = Map<String, dynamic>.from(
      (data['roleplay'] ?? prep['roleplay']) as Map? ?? const {},
    );
    final situationVi = rp['situationVi']?.toString() ?? '';
    final goalVi = rp['goalVi']?.toString() ?? prep['goal']?.toString() ?? '';
    final goalEn = rp['goalEn']?.toString() ?? '';
    final tasks = speakingItems(rp['tasks']);
    final completedIds = <String>{
      for (final id in (data['completedTaskIds'] as List? ?? const []))
        id.toString(),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.grey100),
        boxShadow: [
          BoxShadow(
            color: AppColors.grey900.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (situationVi.isNotEmpty || goalVi.isNotEmpty) ...[
            FigmaCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (situationVi.isNotEmpty) ...[
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppColors.primary25,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.auto_stories_outlined,
                            size: 18,
                            color: AppColors.primary700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text('Tình huống', style: designHeading(16)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      situationVi,
                      style: designText(
                        14.5,
                        color: AppColors.grey800,
                        height: 1.48,
                      ),
                    ),
                  ],
                  if (goalVi.isNotEmpty) ...[
                    if (situationVi.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: AppColors.grey100),
                      const SizedBox(height: 12),
                    ],
                    Text(
                      'Mục tiêu',
                      style: designText(
                        12.5,
                        weight: FontWeight.w700,
                        color: AppColors.primary700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      goalVi,
                      style: designText(
                        15,
                        weight: FontWeight.w600,
                        color: AppColors.grey900,
                        height: 1.38,
                      ),
                    ),
                    if (goalEn.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        goalEn,
                        style: designText(
                          13.5,
                          color: AppColors.grey700,
                          height: 1.38,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            if (tasks.isNotEmpty) const SizedBox(height: 10),
          ],
          if (tasks.isNotEmpty)
            FigmaCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppColors.primary25,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.task_alt_rounded,
                            size: 18,
                            color: AppColors.primary700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('Nhiệm vụ', style: designHeading(16)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary25,
                            borderRadius: AppRadius.pill,
                          ),
                          child: Text(
                            '${completedIds.length}/${tasks.length}',
                            style: designText(
                              12,
                              weight: FontWeight.w700,
                              color: AppColors.primary700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.grey100),
                  for (var i = 0; i < tasks.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, color: AppColors.grey100),
                    RoleplayTaskTile(
                      task: tasks[i],
                      completed: completedIds.contains(
                        tasks[i]['id']?.toString(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _RoleplayBottomActionSheet extends StatelessWidget {
  const _RoleplayBottomActionSheet({
    required this.controller,
    required this.data,
    required this.onStart,
  });

  final SpeakingController controller;
  final Json data;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final canCall =
          data['enabled'] == true &&
          controller.active &&
          !controller.busy &&
          !controller.processing &&
          !controller.recording;
      final helperText = controller.processing
          ? 'Một bài nói đang được chấm. Bạn có thể mở lại từ trang Nói.'
          : data['enabled'] == true
          ? 'Nhân vật AI sẽ mở lời trước · Tối đa 3 phút'
          : 'Nhập vai AI đang tạm dừng. Bạn vẫn xem được học liệu.';
      return Container(
        key: const ValueKey('roleplay-bottom-action-sheet'),
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(top: BorderSide(color: AppColors.grey100)),
          boxShadow: [
            BoxShadow(
              color: Color(0x12132C1C),
              blurRadius: 16,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  helperText,
                  style: designText(12, color: AppColors.grey800),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('roleplay-start-button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.grey900,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                    onPressed: canCall ? onStart : null,
                    icon: const Icon(Icons.mic_rounded),
                    label: const Text('Bắt đầu nhập vai'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class RoleplayTaskTile extends StatelessWidget {
  const RoleplayTaskTile({
    super.key,
    required this.task,
    required this.completed,
  });

  final Json task;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final titleVi = task['titleVi']?.toString() ?? '';
    final titleEn = task['titleEn']?.toString() ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: completed ? AppColors.primary500 : AppColors.grey100,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.check_rounded,
              size: 15,
              color: completed ? Colors.white : AppColors.grey700,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titleVi,
                  style: designText(
                    14.5,
                    weight: FontWeight.w600,
                    color: AppColors.grey900,
                    height: 1.38,
                  ),
                ),
                if (titleEn.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    titleEn,
                    style: designText(
                      13,
                      color: AppColors.grey700,
                      height: 1.38,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showRoleplaySupportSheet(
  BuildContext context, {
  required SpeakingController controller,
  required String title,
  required Json preparation,
  Json roleplay = const {},
  List<dynamic> questions = const [],
  Future<Json> Function()? loadTopicFallback,
  bool lookupEnabled = true,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppColors.grey25,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
  ),
  builder: (sheetContext) {
    final fallbackFuture = preparation.isEmpty && loadTopicFallback != null
        ? loadTopicFallback().catchError((Object _) => const <String, dynamic>{})
        : null;
    return LookupScope(
      enabled: lookupEnabled,
      defaultSource: 'speaking',
      vocabulary: controller.vocabulary,
      child: DraggableScrollableSheet(
        initialChildSize: 0.74,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollController) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: AppColors.primary25,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.headset_mic_outlined,
                      size: 18,
                      color: AppColors.primary700,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Hỗ trợ · $title',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: designHeading(17),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.grey100),
            Expanded(
              child: fallbackFuture == null
                  ? ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      children: [
                        ConversationStudyMaterials(
                          controller: controller,
                          preparation: preparation,
                          questions: questions,
                          collapsible: true,
                          situationVi: roleplay['situationVi']?.toString(),
                          goalVi:
                              roleplay['goalVi']?.toString() ??
                              preparation['goal']?.toString(),
                          goalEn: roleplay['goalEn']?.toString(),
                        ),
                      ],
                    )
                  : FutureBuilder<Json>(
                      future: fallbackFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary600,
                            ),
                          );
                        }
                        final loaded = snapshot.data ?? const {};
                        final loadedPrep = Map<String, dynamic>.from(
                          loaded['preparation'] as Map? ?? preparation,
                        );
                        final loadedQuestions = questions.isNotEmpty
                            ? questions
                            : (loaded['hints'] as List? ?? const []);
                        return ListView(
                          controller: scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                          children: [
                            ConversationStudyMaterials(
                              controller: controller,
                              preparation: loadedPrep,
                              questions: loadedQuestions,
                              collapsible: true,
                              situationVi: roleplay['situationVi']?.toString(),
                              goalVi:
                                  roleplay['goalVi']?.toString() ??
                                  loadedPrep['goal']?.toString(),
                              goalEn: roleplay['goalEn']?.toString(),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  },
);

Future<void> showRoleplayTasksSheet(
  BuildContext context, {
  required List<Json> tasks,
  required Set<String> completedIds,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppColors.grey25,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
  ),
  builder: (sheetContext) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.82,
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.task_alt_rounded,
                size: 20,
                color: AppColors.primary700,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Nhiệm vụ trong cuộc gọi (${completedIds.length}/${tasks.length})',
                  style: designHeading(17),
                ),
              ),
              IconButton(
                tooltip: 'Đóng',
                onPressed: () => Navigator.of(sheetContext).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Flexible(
            child: SingleChildScrollView(
              child: FigmaCard(
                padding: EdgeInsets.zero,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < tasks.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 1, color: AppColors.grey100),
                      RoleplayTaskTile(
                        task: tasks[i],
                        completed: completedIds.contains(
                          tasks[i]['id']?.toString(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  ),
);

const List<({String label, String prompt, String cefr})>
_kCustomRoleplayPresets = [
  (
    label: 'Phỏng vấn Frontend Dev',
    prompt:
        'Phỏng vấn xin việc vị trí Frontend Developer tại một công ty công nghệ quốc tế.',
    cefr: 'B2',
  ),
  (
    label: 'Gọi món quán ăn Nhật',
    prompt: 'Gọi mì ramen, hỏi mức độ mặn và gọi trà xanh tại quán ăn Nhật Bản.',
    cefr: 'A2',
  ),
  (
    label: 'Đổi hàng giao nhầm mẫu',
    prompt:
        'Gọi cho nhân viên chăm sóc khách hàng vì đơn hàng quần áo bị giao nhầm size và xin đổi mới miễn phí.',
    cefr: 'B1',
  ),
  (
    label: 'Thuyết phục duyệt ngân sách',
    prompt:
        'Trình bày đề xuất xin thêm ngân sách marketing quý tới với Giám đốc tài chính khó tính.',
    cefr: 'C1',
  ),
];

Future<Json?> showCustomRoleplayCreatorSheet(
  BuildContext context, {
  required SpeakingController controller,
}) => showModalBottomSheet<Json>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppColors.grey25,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (sheetContext) =>
      _CustomRoleplayCreatorSheet(controller: controller),
);

class _CustomRoleplayCreatorSheet extends StatefulWidget {
  const _CustomRoleplayCreatorSheet({required this.controller});

  final SpeakingController controller;

  @override
  State<_CustomRoleplayCreatorSheet> createState() =>
      _CustomRoleplayCreatorSheetState();
}

class _CustomRoleplayCreatorSheetState
    extends State<_CustomRoleplayCreatorSheet> {
  final TextEditingController _promptController = TextEditingController();
  final TextEditingController _learnerController = TextEditingController();
  final TextEditingController _aiController = TextEditingController();
  String _cefr = 'B1';
  String _voice = 'ava';
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _promptController.dispose();
    _learnerController.dispose();
    _aiController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _promptController.text.trim();
    if (text.length < 5) {
      setState(
        () => _error = 'Hãy mô tả ngắn gọn tình huống (ít nhất 5 ký tự).',
      );
      return;
    }
    if (_submitting || !widget.controller.active) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final created = await widget.controller.repository.createCustomRoleplay(
        prompt: text,
        learnerRole: _learnerController.text.trim(),
        aiRole: _aiController.text.trim(),
        cefrLevel: _cefr,
        defaultVoice: _voice,
      );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } catch (failure) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = failure is ApiFailure
            ? failure.message
            : 'Chưa tạo được tình huống lúc này. Hãy thử lại.';
      });
    }
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: designText(13.5, color: AppColors.grey600, height: 1.4),
    filled: true,
    fillColor: AppColors.grey0,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.grey200),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.grey200),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.primary500, width: 1.5),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final keyboardBottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboardBottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
              child: Row(
                children: [
                  Image.asset(
                    'assets/illustrations/roleplay-custom.png',
                    width: 36,
                    height: 36,
                    fit: BoxFit.contain,
                    cacheWidth: 128,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tự tạo tình huống nhập vai',
                          style: designHeading(17),
                        ),
                        Text(
                          'AI tự sinh bối cảnh, 3 nhiệm vụ & học liệu theo cấp độ',
                          style: designText(12, color: AppColors.grey700),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.grey100),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gợi ý nhanh',
                      style: designText(
                        13,
                        weight: FontWeight.w700,
                        color: AppColors.grey800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final preset in _kCustomRoleplayPresets)
                          ActionChip(
                            backgroundColor: AppColors.grey0,
                            side: const BorderSide(color: AppColors.grey200),
                            label: Text(
                              preset.label,
                              style: designText(
                                12.5,
                                weight: FontWeight.w600,
                                color: AppColors.grey800,
                              ),
                            ),
                            onPressed: _submitting
                                ? null
                                : () => setState(() {
                                    _promptController.text = preset.prompt;
                                    _cefr = preset.cefr;
                                    _error = null;
                                  }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Mô tả tình huống bạn muốn hóa thân *',
                      style: designText(
                        13.5,
                        weight: FontWeight.w700,
                        color: AppColors.grey900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      key: const ValueKey('custom-roleplay-prompt-input'),
                      controller: _promptController,
                      enabled: !_submitting,
                      minLines: 2,
                      maxLines: 4,
                      maxLength: 400,
                      style: designText(14.5, color: AppColors.grey900),
                      decoration: _inputDecoration(
                        'VD: Hỏi đường đến ga tàu điện ngầm ở Tokyo, hoặc thương lượng gia hạn deadline với khách hàng...',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Vai của bạn (tùy chọn)',
                                style: designText(
                                  12.5,
                                  weight: FontWeight.w600,
                                  color: AppColors.grey800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                key: const ValueKey(
                                  'custom-roleplay-learner-input',
                                ),
                                controller: _learnerController,
                                enabled: !_submitting,
                                style: designText(14, color: AppColors.grey900),
                                decoration: _inputDecoration('VD: Ứng viên'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Vai của AI (tùy chọn)',
                                style: designText(
                                  12.5,
                                  weight: FontWeight.w600,
                                  color: AppColors.grey800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                key: const ValueKey('custom-roleplay-ai-input'),
                                controller: _aiController,
                                enabled: !_submitting,
                                style: designText(14, color: AppColors.grey900),
                                decoration: _inputDecoration(
                                  'VD: Nhà tuyển dụng',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Cấp độ ngôn ngữ (CEFR)',
                      style: designText(
                        13.5,
                        weight: FontWeight.w700,
                        color: AppColors.grey900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final lvl in kRoleplayCefrLevels)
                          ChoiceChip(
                            key: ValueKey('custom-roleplay-cefr-$lvl'),
                            label: Text(lvl),
                            selected: _cefr == lvl,
                            selectedColor: AppColors.primary700,
                            backgroundColor: AppColors.grey0,
                            checkmarkColor: Colors.white,
                            side: BorderSide(
                              color: _cefr == lvl
                                  ? AppColors.primary700
                                  : AppColors.grey200,
                            ),
                            labelStyle: designText(
                              13,
                              weight: FontWeight.w700,
                              color: _cefr == lvl
                                  ? Colors.white
                                  : AppColors.grey800,
                            ),
                            onSelected: _submitting
                                ? null
                                : (_) => setState(() => _cefr = lvl),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Giọng nhân vật AI',
                      style: designText(
                        13.5,
                        weight: FontWeight.w700,
                        color: AppColors.grey900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const SizedBox(
                              width: double.infinity,
                              child: Text(
                                'Ava (Nữ)',
                                textAlign: TextAlign.center,
                              ),
                            ),
                            selected: _voice == 'ava',
                            selectedColor: AppColors.primary25,
                            backgroundColor: AppColors.grey0,
                            checkmarkColor: AppColors.primary700,
                            side: BorderSide(
                              color: _voice == 'ava'
                                  ? AppColors.primary500
                                  : AppColors.grey200,
                            ),
                            labelStyle: designText(
                              13.5,
                              weight: FontWeight.w600,
                              color: _voice == 'ava'
                                  ? AppColors.primary700
                                  : AppColors.grey800,
                            ),
                            onSelected: _submitting
                                ? null
                                : (_) => setState(() => _voice = 'ava'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ChoiceChip(
                            label: const SizedBox(
                              width: double.infinity,
                              child: Text(
                                'Brian (Nam)',
                                textAlign: TextAlign.center,
                              ),
                            ),
                            selected: _voice == 'brian',
                            selectedColor: AppColors.primary25,
                            backgroundColor: AppColors.grey0,
                            checkmarkColor: AppColors.primary700,
                            side: BorderSide(
                              color: _voice == 'brian'
                                  ? AppColors.primary500
                                  : AppColors.grey200,
                            ),
                            labelStyle: designText(
                              13.5,
                              weight: FontWeight.w600,
                              color: _voice == 'brian'
                                  ? AppColors.primary700
                                  : AppColors.grey800,
                            ),
                            onSelected: _submitting
                                ? null
                                : (_) => setState(() => _voice = 'brian'),
                          ),
                        ),
                      ],
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: designText(
                          13,
                          weight: FontWeight.w500,
                          color: AppColors.error200,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.grey100)),
              ),
              child: FilledButton.icon(
                key: const ValueKey('custom-roleplay-submit-button'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.grey900,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_awesome_rounded, size: 19),
                label: Text(
                  _submitting
                      ? 'AI đang thiết kế tình huống...'
                      : 'Tạo tình huống với AI',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
