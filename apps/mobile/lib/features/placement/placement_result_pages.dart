import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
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
import '../learning/learning_preview.dart';
import '../profile/profile_constants.dart';
import '../profile/profile_page.dart';
import 'audio_controls.dart';
import '../learning/learning_home_navigation.dart';

void openProfile(BuildContext context, SessionController session) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ProfilePage(session: session)),
    );

Widget profileAction(BuildContext context, SessionController session) =>
    placementProfileAction(context, session, lightOnHero: false);

Widget placementProfileAction(
  BuildContext context,
  SessionController session, {
  bool lightOnHero = true,
}) => Tooltip(
  message: 'Hồ sơ của tôi',
  child: Material(
    color: lightOnHero ? AppColors.white18 : AppColors.grey50,
    shape: CircleBorder(
      side: AppBorders.side(
        lightOnHero ? AppColors.white28 : AppColors.grey100,
      ),
    ),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: () => openProfile(context, session),
      child: SizedBox(
        width: 38,
        height: 38,
        child: Icon(
          Icons.person_outline_rounded,
          size: 20,
          color: lightOnHero ? AppColors.white : AppColors.grey900,
        ),
      ),
    ),
  ),
);

class ResultPage extends StatefulWidget {
  const ResultPage({
    super.key,
    required this.session,
    required this.sessionId,
    this.initialResult,
    this.returnToHomeOnStart = false,
  });
  final SessionController session;
  final String sessionId;
  final Json? initialResult;
  final bool returnToHomeOnStart;
  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  final ScrollController _scrollController = ScrollController();
  bool _scrolled = false;

  late Future<Json> future = widget.initialResult != null
      ? Future.value(widget.initialResult!)
      : widget.session.api.request(
          'GET',
          '/placement/${widget.sessionId}/result',
        );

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

  @override
  Widget build(BuildContext context) => LookupScope.disabled(
    child: FutureBuilder<Json>(
      future: future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Scaffold(
            backgroundColor: AppColors.grey25,
            body: Column(
              children: [
                AssessmentExamTopBar(
                  title: 'Kết quả đầu vào',
                  onBack: Navigator.of(context).canPop()
                      ? () => Navigator.of(context).pop()
                      : null,
                ),
                Expanded(
                  child: snapshot.hasError
                      ? Padding(
                          padding: AppSpacing.allMd,
                          child: Center(
                            child: ErrorNotice(
                              errorMessage(snapshot.error!),
                              onRetry: () => setState(() {
                                future = widget.session.api.request(
                                  'GET',
                                  '/placement/${widget.sessionId}/result',
                                );
                              }),
                            ),
                          ),
                        )
                      : const Center(child: CircularProgressIndicator()),
                ),
              ],
            ),
          );
        }

        final Json result = snapshot.data!;
        final String estimatedCefr = (result['estimatedCefr'] ?? 'A1')
            .toString();
        final int correctCount = (result['correctCount'] as num?)?.toInt() ?? 0;
        final int totalItems = (result['totalItems'] as num?)?.toInt() ?? 10;
        final double accuracy = totalItems > 0
            ? (correctCount / totalItems).clamp(0.0, 1.0)
            : 0.0;
        final bool narrow = MediaQuery.sizeOf(context).width < 350;
        final Map<Object?, Object?> skillsMap =
            result['skills'] as Map<Object?, Object?>? ?? const {};

        const skillEntries = <(String, String, String)>[
          ('reading', 'READING', 'Đọc'),
          ('listening', 'LISTENING', 'Nghe'),
          ('speaking', 'SPEAKING', 'Nói'),
          ('writing', 'WRITING', 'Viết'),
        ];

        return Scaffold(
          backgroundColor: AppColors.grey25,
          body: Stack(
            children: [
              AssessmentHeroBackdrop(scroll: _scrollController, height: 520),
              Column(
                children: [
                  AssessmentHeroTopBar(
                    title: 'Kết quả đầu vào',
                    scrolled: _scrolled,
                    onBack: Navigator.of(context).canPop()
                        ? () => Navigator.of(context).pop()
                        : null,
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
                        // Emerald Botanical Hero Summary
                        Padding(
                          padding: AppSpacing.symmetric(
                            horizontal: narrow ? 4 : 8,
                            vertical: 6,
                          ),
                          child: Column(
                            children: [
                              AssessmentScoreRing(
                                progress: accuracy,
                                centerPrimary: estimatedCefr,
                                centerSecondary: 'CEFR',
                                size: narrow ? 104 : 116,
                                strokeWidth: 11,
                                progressColor: AppColors.emeraldMint280,
                                trackColor: AppColors.white24,
                                primaryColor: AppColors.white,
                                secondaryColor: AppColors.heroTextMuted,
                              ),
                              AppSpacing.gapH12,
                              AssessmentHeroGlassChip(
                                icon: Icons.workspace_premium_rounded,
                                label:
                                    'CEFR $estimatedCefr · $correctCount/$totalItems câu đúng',
                              ),
                              AppSpacing.gapH12,
                              Text(
                                'Đây là điểm xuất phát của bạn',
                                textAlign: TextAlign.center,
                                style: designHeading(
                                  narrow ? 22 : 25,
                                  color: AppColors.white,
                                  height: 1.2,
                                ).copyWith(fontWeight: FontWeight.w800),
                              ),
                              AppSpacing.gapH6,
                              Text(
                                'Đây là đánh giá ban đầu về năng lực tiếng Anh của bạn dựa trên bài kiểm tra vừa rồi.',
                                textAlign: TextAlign.center,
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
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const AssessmentSectionHeader(
                                icon: Icons.bar_chart_rounded,
                                title: 'Đánh giá theo kỹ năng',
                              ),
                              AppSpacing.gapH14,
                              for (var i = 0; i < skillEntries.length; i++) ...[
                                if (i > 0) AppSpacing.gapH10,
                                _SkillCard(
                                  skillCode: skillEntries[i].$2,
                                  name: skillEntries[i].$3,
                                  data:
                                      (skillsMap[skillEntries[i].$1]
                                          as Map<Object?, Object?>?) ??
                                      const {},
                                ),
                              ],
                            ],
                          ),
                        ),
                        AppSpacing.gapH12,
                        Container(
                          padding: AppSpacing.all12,
                          decoration: BoxDecoration(
                            color: AppColors.grey0,
                            borderRadius: AppRadius.cardSm,
                            border: AppBorders.subtle,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                size: 17,
                                color: AppColors.grey600,
                              ),
                              AppSpacing.gapW8,
                              Expanded(
                                child: Text(
                                  'Kết quả sơ bộ theo tỷ lệ trả lời đúng; chưa phải chứng nhận CEFR.',
                                  style: designText(
                                    12.5,
                                    color: AppColors.grey700,
                                    height: 1.4,
                                  ),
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: 48,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              if (widget.returnToHomeOnStart) {
                                Navigator.of(context).pop();
                                return;
                              }
                              if (LearningHomeNavigation.hasHome(context)) {
                                LearningHomeNavigation.go(context);
                                return;
                              }
                              widget.session.acceptPlacementResult(
                                widget.sessionId,
                                result,
                              );
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute<void>(
                                  settings: const RouteSettings(
                                    name: LearningPreview.routeName,
                                  ),
                                  builder: (_) => LearningPreview(
                                    account: widget.session,
                                    onLogout: widget.session.logout,
                                  ),
                                ),
                                (_) => false,
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.grey900,
                              foregroundColor: AppColors.white,
                              elevation: 0,
                              shape: const StadiumBorder(),
                            ),
                            child: Text(
                              widget.returnToHomeOnStart
                                  ? 'Bắt đầu học'
                                  : 'Về trang chủ',
                              style: AppTextStyles.button.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        ),
                        AppSpacing.gapH8,
                        SizedBox(
                          height: 44,
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ReviewPage(
                                  session: widget.session,
                                  sessionId: widget.sessionId,
                                ),
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.grey900,
                              backgroundColor: AppColors.grey5,
                              side: AppBorders.side(AppColors.grey200),
                              shape: const StadiumBorder(),
                            ),
                            child: Text(
                              'Xem lại bài làm',
                              style: designText(
                                14.5,
                                weight: FontWeight.w600,
                                color: AppColors.grey900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _SkillCard extends StatelessWidget {
  const _SkillCard({
    required this.skillCode,
    required this.name,
    required this.data,
  });

  final String skillCode;
  final String name;
  final Map<Object?, Object?> data;

  @override
  Widget build(BuildContext context) {
    final String? level = data['estimatedCefr'] as String?;
    final bool assessed = level != null && data['status'] != 'NOT_ASSESSED';
    final palette = assessmentToneColors(AssessmentSkillTone.emerald);
    final int activeIdx = assessed ? allCefrLevels.indexOf(level) : -1;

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AssessmentSkillIconBadge(
                skill: skillCode,
                size: 36,
                iconSize: 18,
                muted: !assessed,
                tone: AssessmentSkillTone.emerald,
              ),
              AppSpacing.gapW10,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: designText(
                                    15,
                                    weight: FontWeight.w700,
                                    color: AppColors.grey900,
                                  ),
                                ),
                              ),
                              if (assessed) ...[
                                AppSpacing.gapW8,
                                AssessmentPillBadge(
                                  label: level,
                                  background: palette.badgeBg,
                                  foreground: palette.accent,
                                  borderColor: palette.badgeBorder,
                                  fontSize: 11.5,
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!assessed) ...[
                          AppSpacing.gapW8,
                          const AssessmentPillBadge(
                            label: 'Chưa đánh giá',
                            background: AppColors.grey50,
                            foreground: AppColors.grey700,
                            borderColor: AppColors.grey200,
                            fontSize: 11.5,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      assessed
                          ? 'Sơ bộ · ${data['correctCount']}/${data['totalItems']} câu đúng'
                          : 'Đánh giá trong lộ trình học $name',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: designText(12, color: AppColors.grey600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (assessed) ...[
            AppSpacing.gapH12,
            Row(
              children: [
                for (var i = 0; i < allCefrLevels.length; i++) ...[
                  if (i > 0) const SizedBox(width: 5),
                  Expanded(
                    child: Container(
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == activeIdx
                            ? palette.accent
                            : i < activeIdx
                            ? palette.badgeBg
                            : AppColors.white,
                        borderRadius: AppRadius.tagRadius,
                        border: AppBorders.solid(
                          i == activeIdx
                              ? palette.accent
                              : i < activeIdx
                              ? palette.badgeBorder
                              : AppColors.grey200,
                        ),
                      ),
                      child: Text(
                        allCefrLevels[i],
                        style: designText(
                          12,
                          weight: i == activeIdx
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: i == activeIdx
                              ? AppColors.white
                              : i < activeIdx
                              ? palette.accent
                              : AppColors.grey600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class ReviewPage extends StatefulWidget {
  const ReviewPage({
    super.key,
    required this.session,
    required this.sessionId,
    this.initialIndex = 0,
  });
  final SessionController session;
  final String sessionId;
  final int initialIndex;
  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  late Future<Json> future = widget.session.api.request(
    'GET',
    '/placement/${widget.sessionId}/review',
  );
  late int position = widget.initialIndex;
  bool mistakesOnly = false;

  @override
  Widget build(BuildContext context) => LookupScope.disabled(
    child: FutureBuilder<Json>(
      future: future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Scaffold(
            backgroundColor: AppColors.grey25,
            body: Column(
              children: [
                AssessmentExamTopBar(
                  title: 'Xem lại bài làm',
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: snapshot.hasError
                      ? Padding(
                          padding: AppSpacing.allMd,
                          child: Center(
                            child: ErrorNotice(
                              errorMessage(snapshot.error!),
                              onRetry: () => setState(() {
                                future = widget.session.api.request(
                                  'GET',
                                  '/placement/${widget.sessionId}/review',
                                );
                              }),
                            ),
                          ),
                        )
                      : const Center(child: CircularProgressIndicator()),
                ),
              ],
            ),
          );
        }

        final Json data = snapshot.data!;
        final bool completed = data['status'] == 'COMPLETED';
        final List<Map<Object?, Object?>> all = (data['items'] as List)
            .cast<Map<Object?, Object?>>();
        final List<Map<Object?, Object?>> wrong = all
            .where((e) => e['isCorrect'] == false)
            .toList();
        final List<Map<Object?, Object?>> items = mistakesOnly ? wrong : all;

        if (items.isEmpty) {
          return Scaffold(
            backgroundColor: AppColors.grey25,
            body: Column(
              children: [
                AssessmentExamTopBar(
                  title: 'Xem lại bài làm',
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: AppSpacing.allMd,
                      child: AssessmentSurfaceCard(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: AppColors.primary25,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_circle_outline_rounded,
                                color: AppColors.primary700,
                              ),
                            ),
                            AppSpacing.gapH10,
                            Text(
                              mistakesOnly
                                  ? 'Không có câu sai.'
                                  : 'Bạn chưa nộp câu trả lời nào.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyStrong,
                            ),
                            if (mistakesOnly) ...[
                              AppSpacing.gapH10,
                              OutlinedButton(
                                onPressed: () =>
                                    setState(() => mistakesOnly = false),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary700,
                                  side: AppBorders.side(AppColors.primary200),
                                  shape: const StadiumBorder(),
                                ),
                                child: const Text('Tất cả'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final int current = position.clamp(0, items.length - 1);
        final Map<Object?, Object?> item = items[current];
        final List<String> options = (item['options'] as List).cast<String>();
        final String? itemSkill = item['skill']?.toString();

        return Scaffold(
          backgroundColor: AppColors.grey25,
          body: Column(
            children: [
              AssessmentExamTopBar(
                title:
                    'Xem lại câu ${(item['index'] as int) + 1}/${all.length}',
                skill: itemSkill,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              Container(
                color: AppColors.grey0,
                padding: AppSpacing.fromLTRB(
                  AppSpacing.horizontal(context),
                  10,
                  AppSpacing.horizontal(context),
                  10,
                ),
                child: Row(
                  children: [
                    _filter(
                      'Tất cả',
                      !mistakesOnly,
                      () => setState(() {
                        mistakesOnly = false;
                        position = 0;
                      }),
                    ),
                    if (completed) ...[
                      AppSpacing.gapW8,
                      _filter(
                        'Câu sai (${wrong.length})',
                        mistakesOnly,
                        () => setState(() {
                          mistakesOnly = true;
                          position = 0;
                        }),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.grey100),
              Expanded(
                child: ListView(
                  key: ValueKey('review-${item['index']}'),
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
                    if (item['mediaUrl'] is String) ...[
                      AudioControls(
                        key: ValueKey('review-audio-${item['index']}'),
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
                    for (var i = 0; i < options.length; i++)
                      if (options[i] == item['selectedOption'] ||
                          completed && options[i] == item['correctOption'])
                        Padding(
                          padding: AppSpacing.bottom12,
                          child: AnswerOption(
                            index: i,
                            text: options[i],
                            chosen: item['selectedOption'] == options[i],
                            selected: item['selectedOption'] == options[i],
                            correct: completed
                                ? item['correctOption'] == options[i]
                                : null,
                          ),
                        ),
                    if (completed && item['explanation'] != null) ...[
                      AppSpacing.gapH4,
                      AssessmentSurfaceCard(
                        borderColor: AppColors.primary200,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AssessmentSectionHeader(
                              icon: Icons.lightbulb_outline_rounded,
                              title: 'Lời giải',
                              iconBg: AppColors.primary25,
                              iconFg: AppColors.primary700,
                            ),
                            AppSpacing.gapH10,
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Container(
                                    width: 3,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary500,
                                      borderRadius: AppRadius.pill,
                                    ),
                                  ),
                                  AppSpacing.gapW10,
                                  Expanded(
                                    child: Text(
                                      item['explanation'] as String,
                                      style: AppTextStyles.body.copyWith(
                                        color: AppColors.grey800,
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    AppSpacing.gapH14,
                    Container(
                      padding: AppSpacing.all12,
                      decoration: BoxDecoration(
                        color: AppColors.grey0,
                        borderRadius: AppRadius.cardSm,
                        border: AppBorders.subtle,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 16,
                            color: AppColors.grey600,
                          ),
                          AppSpacing.gapW8,
                          Expanded(
                            child: Text(
                              completed
                                  ? 'Đáp án đã nộp được khóa.'
                                  : 'Các câu đã nộp được khóa. Đáp án và giải thích sẽ mở sau khi hoàn tất toàn bài.',
                              style: designText(
                                12.5,
                                color: AppColors.grey700,
                                height: 1.35,
                              ),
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
                child: Row(
                  children: [
                    SizedBox(
                      width: 46,
                      height: 46,
                      child: OutlinedButton(
                        onPressed: () => setState(
                          () => position =
                              (current - 1 + items.length) % items.length,
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          backgroundColor: AppColors.grey5,
                          foregroundColor: AppColors.grey900,
                          side: AppBorders.side(AppColors.grey200),
                          shape: const CircleBorder(),
                        ),
                        child: const Icon(Icons.chevron_left_rounded, size: 22),
                      ),
                    ),
                    AppSpacing.gapW10,
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: ElevatedButton(
                          key: const Key('nextReview'),
                          onPressed: () => setState(
                            () => position = (current + 1) % items.length,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.grey900,
                            foregroundColor: AppColors.white,
                            elevation: 0,
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            mistakesOnly
                                ? 'Câu sai tiếp theo'
                                : 'Câu tiếp theo',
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
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _filter(String text, bool selected, VoidCallback onPressed) =>
      OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 36),
          shape: const StadiumBorder(),
          padding: AppSpacing.symmetric(horizontal: 16, vertical: 6),
          backgroundColor: selected ? AppColors.primary25 : AppColors.grey5,
          side: selected
              ? AppBorders.side(AppColors.primary600)
              : AppBorders.side(AppColors.grey200),
        ),
        onPressed: onPressed,
        child: Text(
          text,
          style: designText(
            13.5,
            weight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.primary700 : AppColors.grey800,
          ),
        ),
      );
}
