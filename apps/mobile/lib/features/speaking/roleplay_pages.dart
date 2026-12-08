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


part 'roleplay_catalogue_cards.dart';
part 'roleplay_briefing_page.dart';
part 'roleplay_sheets.dart';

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

