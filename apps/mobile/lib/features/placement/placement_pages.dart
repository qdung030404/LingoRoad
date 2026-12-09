import 'package:flutter/material.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/assessment_ui.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../auth/session_controller.dart';
import '../common.dart';
import 'audio_controls.dart';
import 'placement_controller.dart';
import 'placement_result_pages.dart';

export 'placement_result_pages.dart';

class PlacementHome extends StatefulWidget {
  const PlacementHome({super.key, required this.session});
  final SessionController session;
  @override
  State<PlacementHome> createState() => _PlacementHomeState();
}

class _PlacementHomeState extends State<PlacementHome> {
  final ScrollController _scrollController = ScrollController();
  bool _scrolled = false;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final bool next =
        _scrollController.hasClients && _scrollController.offset > 12;
    if (next != _scrolled && mounted) {
      setState(() => _scrolled = next);
    }
  }

  Future<void> begin() async {
    setState(() {
      busy = true;
      error = null;
    });
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuestionPage(session: widget.session),
      ),
    );
    try {
      await widget.session.refreshPlacement();
    } catch (e) {
      if (mounted) setState(() => error = errorMessage(e));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final bool resume = widget.session.placement['status'] == 'IN_PROGRESS';
    final int doneQuestions =
        (widget.session.placement['currentIndex'] as num?)?.toInt() ?? 0;
    final bool narrow = MediaQuery.sizeOf(context).width < 350;

    return LookupScope.disabled(
      child: Scaffold(
        backgroundColor: AppColors.grey25,
        body: Stack(
          children: [
            AssessmentHeroBackdrop(scroll: _scrollController, height: 460),
            Column(
              children: [
                AssessmentHeroTopBar(
                  title: 'Kiểm tra đầu vào',
                  scrolled: _scrolled,
                  trailing: placementProfileAction(
                    context,
                    widget.session,
                    lightOnHero: !_scrolled,
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: _scrollController,
                    padding: AppSpacing.fromLTRB(
                      AppSpacing.horizontal(context),
                      AppSpacing.sm,
                      AppSpacing.horizontal(context),
                      24,
                    ),
                    children: [
                      Padding(
                        padding: AppSpacing.symmetric(
                          horizontal: 2,
                          vertical: 6,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                AssessmentHeroGlassChip(
                                  icon: Icons.timer_outlined,
                                  label: resume
                                      ? 'Đã làm $doneQuestions/10 câu'
                                      : 'Khoảng 10-15 phút',
                                ),
                                const AssessmentHeroGlassChip(
                                  icon: Icons.layers_outlined,
                                  label: '2 phần: Đọc - Nghe',
                                ),
                              ],
                            ),
                            AppSpacing.gapH14,
                            Text(
                              resume
                                  ? 'Tiếp tục bài kiểm tra'
                                  : 'Cùng tìm điểm xuất phát của bạn',
                              style: designHeading(
                                narrow ? 24 : 28,
                                color: AppColors.white,
                                height: 1.18,
                              ).copyWith(fontWeight: FontWeight.w800),
                            ),
                            AppSpacing.gapH8,
                            Text(
                              resume
                                  ? 'Tiến độ của bạn đã được lưu lại. Hoàn thành nốt các câu còn lại để nhận lộ trình phù hợp.'
                                  : 'Bài đánh giá nhanh giúp xác định trình độ CEFR ban đầu và cá nhân hóa lộ trình học hằng ngày.',
                              style: designText(
                                13.5,
                                color: AppColors.heroTextMuted,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppSpacing.gapH16,
                      AssessmentSurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AssessmentSectionHeader(
                              icon: Icons.grid_view_rounded,
                              title: 'Cấu trúc bài kiểm tra',
                            ),
                            AppSpacing.gapH12,
                            Row(
                              children: [
                                Expanded(
                                  child: _PlacementPartTile(
                                    skill: 'READING',
                                    title: 'Phần 1 · Đọc',
                                    subtitle: '5 câu đọc hiểu',
                                  ),
                                ),
                                AppSpacing.gapW10,
                                Expanded(
                                  child: _PlacementPartTile(
                                    skill: 'LISTENING',
                                    title: 'Phần 2 · Nghe',
                                    subtitle: '5 câu nghe hiểu',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      AppSpacing.gapH14,
                      AssessmentSurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AssessmentSectionHeader(
                              icon: Icons.auto_awesome_rounded,
                              title: 'Cách hoạt động',
                            ),
                            AppSpacing.gapH14,
                            for (final (idx, entry) in [
                              (
                                Icons.tune_rounded,
                                AppColors.mint95,
                                AppColors.primary700,
                                'Thích ứng với năng lực của bạn',
                                'Độ khó câu hỏi sẽ thay đổi dựa trên câu trả lời của bạn.',
                              ),
                              (
                                Icons.checklist_rounded,
                                AppColors.petrolIconBg,
                                AppColors.petrolInk,
                                'Làm bài theo từng bước',
                                'Hoàn thành từng câu hỏi và tiếp tục theo hướng dẫn trên màn hình.',
                              ),
                              (
                                Icons.insights_rounded,
                                AppColors.amber80,
                                AppColors.amber850,
                                'Đánh giá sát với năng lực thực tế',
                                'Hãy chọn đáp án phù hợp nhất với khả năng hiện tại của bạn.',
                              ),
                            ].indexed) ...[
                              if (idx > 0) AppSpacing.gapH12,
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: entry.$2,
                                      borderRadius: AppRadius.smRadius,
                                    ),
                                    child: Icon(
                                      entry.$1,
                                      size: 19,
                                      color: entry.$3,
                                    ),
                                  ),
                                  AppSpacing.gapW12,
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          entry.$4,
                                          style: designText(
                                            14.5,
                                            weight: FontWeight.w700,
                                            color: AppColors.grey900,
                                            height: 1.25,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          entry.$5,
                                          style: designText(
                                            13,
                                            color: AppColors.grey700,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (error != null) ...[
                        AppSpacing.gapH12,
                        ErrorNotice(error!),
                      ],
                    ],
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.grey0,
                    border: const Border(top: AppBorders.subtleSide),
                    boxShadow: AppShadows.bottomBar,
                  ),
                  padding: AppSpacing.fromLTRB(
                    AppSpacing.horizontal(context),
                    12,
                    AppSpacing.horizontal(context),
                    MediaQuery.paddingOf(context).bottom + 14,
                  ),
                  child: SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: busy ? null : begin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.grey900,
                        foregroundColor: AppColors.white,
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      child: busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : Text(
                              resume
                                  ? 'Tiếp tục bài đang làm'
                                  : 'Bắt đầu kiểm tra',
                              style: AppTextStyles.button.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.white,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PlacementPartTile extends StatelessWidget {
  const _PlacementPartTile({
    required this.skill,
    required this.title,
    required this.subtitle,
  });

  final String skill;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final AssessmentSkillTone tone = skill == 'LISTENING'
        ? AssessmentSkillTone.petrol
        : AssessmentSkillTone.emerald;
    return Container(
      padding: AppSpacing.all12,
      decoration: BoxDecoration(
        color: AppColors.grey25,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.subtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AssessmentSkillIconBadge(
            skill: skill,
            size: 34,
            iconSize: 18,
            tone: tone,
          ),
          AppSpacing.gapH8,
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: designText(
              14,
              weight: FontWeight.w700,
              color: AppColors.grey900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: designText(12, color: AppColors.grey600),
          ),
        ],
      ),
    );
  }
}

class QuestionPage extends StatefulWidget {
  const QuestionPage({super.key, required this.session});
  final SessionController session;
  @override
  State<QuestionPage> createState() => _QuestionPageState();
}

class _QuestionPageState extends State<QuestionPage> {
  late final controller = PlacementController(widget.session.api);
  final ScrollController _transitionScroll = ScrollController();
  bool listeningReady = false, audioVisible = true;

  @override
  void initState() {
    super.initState();
    controller.start();
  }

  @override
  void dispose() {
    _transitionScroll.dispose();
    controller.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() => audioVisible = false);
    await controller.submit();
    if (!mounted) return;
    if (controller.result != null) {
      widget.session.acceptPlacementResult(
        controller.sessionId!,
        controller.result!,
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ResultPage(
            session: widget.session,
            sessionId: controller.sessionId!,
            initialResult: controller.result,
          ),
        ),
      );
    } else {
      setState(() => audioVisible = true);
    }
  }

  Future<void> review() async {
    setState(() => audioVisible = false);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReviewPage(
          session: widget.session,
          sessionId: controller.sessionId!,
          initialIndex: (controller.item?['index'] as int? ?? 1) - 1,
        ),
      ),
    );
    if (mounted) setState(() => audioVisible = true);
  }

  void _showGuideSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.grey0,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.bottomSheetRadius,
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: AppSpacing.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AssessmentSectionHeader(
                icon: Icons.help_outline_rounded,
                title: 'Hướng dẫn làm bài',
              ),
              AppSpacing.gapH12,
              Text(
                'Chọn đáp án rồi bấm Tiếp theo. Đáp án đã nộp được khóa; bạn có thể xem lại bằng nút danh sách câu hỏi.',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.grey800,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LookupScope.disabled(
    child: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final item = controller.item;
        if (item == null) {
          return Scaffold(
            backgroundColor: AppColors.grey25,
            body: Column(
              children: [
                AssessmentExamTopBar(
                  title: 'Kiểm tra đầu vào',
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: controller.busy
                      ? const Center(child: CircularProgressIndicator())
                      : Padding(
                          padding: AppSpacing.allMd,
                          child: Center(
                            child: ErrorNotice(
                              controller.error ??
                                  'Không tải được bài kiểm tra.',
                              onRetry: controller.start,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          );
        }

        final bool listening = item['skill'] == 'LISTENING';
        if (listening && !listeningReady) {
          return _buildListeningTransition(context);
        }

        final int index = item['index'] as int;
        final int sectionIndex = item['sectionIndex'] as int? ?? index % 5;
        final List<String> options = (item['options'] as List).cast<String>();
        final String skill = listening ? 'LISTENING' : 'READING';
        final palette = assessmentToneColors(AssessmentSkillTone.emerald);

        return Scaffold(
          backgroundColor: AppColors.grey25,
          body: Column(
            children: [
              AssessmentExamTopBar(
                title: listening ? 'Phần 2 · Nghe' : 'Phần 1 · Đọc',
                skill: skill,
                onBack: () => Navigator.of(context).maybePop(),
                trailing: Tooltip(
                  message: 'Hướng dẫn làm bài',
                  child: Material(
                    color: AppColors.grey25,
                    shape: const CircleBorder(side: AppBorders.subtleSide),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _showGuideSheet(context),
                      child: const SizedBox(
                        width: 38,
                        height: 38,
                        child: Icon(
                          Icons.help_outline_rounded,
                          size: 20,
                          color: AppColors.grey800,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                color: AppColors.grey0,
                padding: AppSpacing.fromLTRB(
                  AppSpacing.horizontal(context),
                  10,
                  AppSpacing.horizontal(context),
                  12,
                ),
                child: Column(
                  children: [
                    SectionProgress(index: index),
                    AppSpacing.gapH10,
                    Row(
                      children: [
                        Semantics(
                          label: 'Câu ${index + 1}/${controller.totalItems}',
                          child: Text(
                            'Câu ${sectionIndex + 1}/5',
                            key: const Key('questionNumber'),
                            style: designText(
                              13.5,
                              weight: FontWeight.w700,
                              color: AppColors.grey900,
                            ).copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        AssessmentPillBadge(
                          label: listening ? 'Phần 2/2' : 'Phần 1/2',
                          background: palette.badgeBg,
                          foreground: palette.accent,
                          borderColor: palette.badgeBorder,
                          fontSize: 11.5,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.grey100),
              Expanded(
                child: ListView(
                  key: ValueKey(item['id']),
                  padding: AppSpacing.fromLTRB(
                    AppSpacing.horizontal(context),
                    16,
                    AppSpacing.horizontal(context),
                    20,
                  ),
                  children: [
                    if (item['passage'] is String &&
                        (item['passage'] as String).isNotEmpty) ...[
                      PassageCard(passage: item['passage'] as String),
                      AppSpacing.gapH16,
                    ],
                    if (listening && audioVisible && item['mediaUrl'] != null) ...[
                      AudioControls(
                        key: ValueKey(item['id']),
                        url: Uri.parse(
                          widget.session.api.config.apiBaseUrl,
                        ).resolve(item['mediaUrl'] as String).toString(),
                      ),
                      AppSpacing.gapH16,
                    ],
                    Text(
                      item['prompt'] as String,
                      style: designHeading(
                        18,
                        color: AppColors.grey900,
                        height: 1.38,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                    AppSpacing.gapH14,
                    for (var i = 0; i < options.length; i++) ...[
                      AssessmentOptionCard(
                        key: ValueKey('option-$i'),
                        index: i,
                        label: options[i],
                        selected: controller.selected == i,
                        accentColor: AppColors.primary700,
                        onTap: controller.busy
                            ? null
                            : () => controller.select(i),
                      ),
                      AppSpacing.gapH10,
                    ],
                    if (controller.error != null) ...[
                      AppSpacing.gapH6,
                      ErrorNotice(controller.error!),
                    ],
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.grey0,
                  border: const Border(top: AppBorders.subtleSide),
                  boxShadow: AppShadows.bottomBar,
                ),
                padding: AppSpacing.fromLTRB(
                  AppSpacing.horizontal(context),
                  12,
                  AppSpacing.horizontal(context),
                  MediaQuery.paddingOf(context).bottom + 14,
                ),
                child: QuestionToolbar(
                  progress: '${sectionIndex + 1}/5',
                  onReview: review,
                  canReview: index > 0 && !controller.busy,
                  label: index == controller.totalItems - 1
                      ? 'Nộp bài'
                      : 'Tiếp theo',
                  onNext: controller.selected == null ? null : submit,
                  busy: controller.busy,
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _buildListeningTransition(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    return Scaffold(
      backgroundColor: AppColors.grey25,
      body: Stack(
        children: [
          AssessmentHeroBackdrop(
            scroll: _transitionScroll,
            height: 400,
            tone: AssessmentHeroTone.emerald,
          ),
          Column(
            children: [
              AssessmentHeroTopBar(
                title: 'Phần 2 · Nghe',
                onBack: () => Navigator.of(context).maybePop(),
              ),
              Expanded(
                child: ListView(
                  controller: _transitionScroll,
                  padding: AppSpacing.fromLTRB(
                    AppSpacing.horizontal(context),
                    12,
                    AppSpacing.horizontal(context),
                    24,
                  ),
                  children: [
                    Padding(
                      padding: AppSpacing.symmetric(horizontal: 2, vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AssessmentHeroGlassChip(
                            icon: Icons.check_circle_outline_rounded,
                            label: 'Hoàn thành Phần 1 · Đọc',
                          ),
                          AppSpacing.gapH14,
                          Text(
                            'Sẵn sàng cho phần Nghe?',
                            style: designHeading(
                              narrow ? 24 : 28,
                              color: AppColors.white,
                              height: 1.18,
                            ).copyWith(fontWeight: FontWeight.w800),
                          ),
                          AppSpacing.gapH12,
                          const SectionProgress(index: 5),
                        ],
                      ),
                    ),
                    AppSpacing.gapH20,
                    AssessmentSurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AssessmentSectionHeader(
                            icon: Icons.headphones_rounded,
                            title: '5 câu hỏi · Nghe và chọn đáp án',
                            iconBg: AppColors.mint95,
                            iconFg: AppColors.primary700,
                          ),
                          AppSpacing.gapH12,
                          Text(
                            'Đáp án phần Đọc đã được lưu. Hãy bật âm lượng hoặc dùng tai nghe để nghe rõ từng đoạn hội thoại.',
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.grey800,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.grey0,
                  border: const Border(top: AppBorders.subtleSide),
                  boxShadow: AppShadows.bottomBar,
                ),
                padding: AppSpacing.fromLTRB(
                  AppSpacing.horizontal(context),
                  12,
                  AppSpacing.horizontal(context),
                  MediaQuery.paddingOf(context).bottom + 14,
                ),
                child: SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => setState(() => listeningReady = true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.grey900,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      'Bắt đầu phần Nghe',
                      style: AppTextStyles.button.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                      ),
                    ),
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

class QuestionToolbar extends StatelessWidget {
  const QuestionToolbar({
    super.key,
    required this.progress,
    required this.onReview,
    required this.canReview,
    required this.label,
    this.onNext,
    this.busy = false,
  });
  final String progress, label;
  final VoidCallback onReview;
  final VoidCallback? onNext;
  final bool canReview, busy;

  @override
  Widget build(BuildContext context) {
    final bool canSubmit = onNext != null && !busy;
    return Row(
      children: [
        SizedBox(
          width: 46,
          height: 46,
          child: OutlinedButton(
            onPressed: canReview ? onReview : null,
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              backgroundColor: AppColors.grey5,
              foregroundColor: AppColors.grey900,
              disabledForegroundColor: AppColors.grey400,
              side: AppBorders.side(AppColors.grey200),
              shape: const CircleBorder(),
            ),
            child: const Icon(Icons.chevron_left_rounded, size: 22),
          ),
        ),
        AppSpacing.gapW8,
        SizedBox(
          height: 46,
          child: OutlinedButton.icon(
            onPressed: busy ? null : onReview,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.grey5,
              foregroundColor: AppColors.grey900,
              side: AppBorders.side(AppColors.grey200),
              shape: const StadiumBorder(),
              padding: AppSpacing.symmetric(horizontal: 14),
            ),
            icon: const Icon(Icons.grid_view_rounded, size: 17),
            label: Text(
              progress,
              style: designText(
                14,
                weight: FontWeight.w700,
                color: AppColors.grey900,
              ).copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        AppSpacing.gapW10,
        Expanded(
          child: SizedBox(
            key: const Key('submitAnswer'),
            height: 46,
            child: ElevatedButton(
              onPressed: canSubmit ? onNext : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.grey900,
                foregroundColor: AppColors.white,
                disabledBackgroundColor: AppColors.grey200,
                disabledForegroundColor: AppColors.grey500,
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : Text(
                      label,
                      style: AppTextStyles.button.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: canSubmit ? AppColors.white : AppColors.grey500,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
