import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../auth/session_controller.dart';
import '../common.dart';
import '../learning/learning_preview.dart';
import '../profile/profile_page.dart';
import 'audio_controls.dart';

void openProfile(BuildContext context, SessionController session) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ProfilePage(session: session)),
    );

Widget profileAction(BuildContext context, SessionController session) =>
    IconButton(
      tooltip: context.tr('placement.result.profileTooltip'),
      onPressed: () => openProfile(context, session),
      icon: const FigmaAsset('register/imgVuesaxBulkUserSquare', size: 20),
    );

class ResultPage extends StatefulWidget {
  const ResultPage({
    super.key,
    required this.session,
    required this.sessionId,
    this.initialResult,
  });
  final SessionController session;
  final String sessionId;
  final Json? initialResult;
  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  late Future<Json> future = widget.initialResult != null
      ? Future.value(widget.initialResult!)
      : widget.session.api.request(
          'GET',
          '/placement/${widget.sessionId}/result',
        );
  @override
  Widget build(BuildContext context) => LookupScope.disabled(
    child: FutureBuilder<Json>(
      future: future,
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return FigmaPage(
          child: snapshot.hasError
              ? PageBody(
                  children: [
                    ErrorNotice(
                      errorMessage(snapshot.error!),
                      onRetry: () => setState(() {
                        future = widget.session.api.request(
                          'GET',
                          '/placement/${widget.sessionId}/result',
                        );
                      }),
                    ),
                  ],
                )
              : const Center(child: CircularProgressIndicator()),
        );
      }
      final result = snapshot.data!;
      return FigmaPage(
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomAppButton(
              text: context.tr('placement.result.startLearning'),
              onPressed: () {
                widget.session.acceptPlacementResult(widget.sessionId, result);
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
            ),
            AppSpacing.gapH12,
            CustomAppButton(
              text: context.tr('placement.result.reviewAnswers'),
              isSecondary: true,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ReviewPage(
                    session: widget.session,
                    sessionId: widget.sessionId,
                  ),
                ),
              ),
            ),
          ],
        ),
        child: ListView(
          padding: AppSpacing.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    context.tr('placement.result.headline'),
                    style: designHeading(AppTextSizes.hero, height: 1),
                  ),
                ),
                profileAction(context, widget.session),
              ],
            ),
            AppSpacing.gapH16,
            Text(
              context.tr('placement.result.subtitle'),
              style: designText(AppTextSizes.xl, color: AppColors.grey800),
            ),
            AppSpacing.gapH32,
            for (final skill in {
              'reading': context.tr('placement.result.skills.reading'),
              'listening': context.tr('placement.result.skills.listening'),
              'speaking': context.tr('placement.result.skills.speaking'),
              'writing': context.tr('placement.result.skills.writing'),
            }.entries)
              Padding(
                padding: AppSpacing.bottom12,
                child: _SkillCard(
                  name: skill.value,
                  data:
                      ((result['skills'] as Map<Object?, Object?>? ??
                              const {})[skill.key]
                          as Map<Object?, Object?>?) ??
                      const {},
                ),
              ),
            Text(
              context.tr(
                'placement.result.summaryLine',
                args: <String, Object?>{
                  'cefr': result['estimatedCefr'],
                  'correct': result['correctCount'],
                  'total': result['totalItems'],
                },
              ),
              style: designText(AppTextSizes.sm, color: AppColors.grey800),
            ),
            AppSpacing.gapH8,
            Text(
              context.tr('placement.result.preliminaryDisclaimer'),
              style: designText(AppTextSizes.sm, color: AppColors.grey800),
            ),
          ],
        ),
      );
    },
    ),
  );
}

class _SkillCard extends StatelessWidget {
  const _SkillCard({required this.name, required this.data});
  final String name;
  final Map<Object?, Object?> data;
  @override
  Widget build(BuildContext context) {
    final level = data['estimatedCefr'] as String?;
    final assessed = level != null && data['status'] != 'NOT_ASSESSED';
    return FigmaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: designText(AppTextSizes.xl, weight: FontWeight.w500),
                ),
              ),
              if (assessed)
                Expanded(
                  child: Text(
                    level,
                    textAlign: TextAlign.center,
                    style: designHeading(
                      AppTextSizes.headline,
                      color: AppColors.primary500,
                    ),
                  ),
                ),
              Expanded(
                child: Text(
                  assessed
                      ? context.tr(
                          'placement.result.skillPreliminary',
                          args: <String, Object?>{
                            'correct': data['correctCount'],
                            'total': data['totalItems'],
                          },
                        )
                      : context.tr('placement.result.skillNotAssessed'),
                  style: designText(AppTextSizes.sm),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
          if (assessed) ...[
            AppSpacing.gapH16,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final value in ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'])
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == level
                          ? AppColors.primary25
                          : AppColors.white,
                      border: value == level
                          ? AppBorders.primaryLight
                          : AppBorders.outline,
                      borderRadius: AppRadius.tagRadius,
                    ),
                    child: Text(
                      value,
                      style: designText(
                        AppTextSizes.base,
                        weight: FontWeight.w500,
                        color: value == level
                            ? AppColors.primary500
                            : AppColors.grey900,
                      ),
                    ),
                  ),
              ],
            ),
          ] else ...[
            AppSpacing.gapH8,
            Text(
              context.tr(
                'placement.result.assessSkillCta',
                args: <String, Object?>{'skill': name},
              ),
              style: designText(
                AppTextSizes.base,
                color: AppColors.primary500,
              ).copyWith(decoration: TextDecoration.underline),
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
        return FigmaPage(
          title: context.tr('placement.review.title'),
          child: snapshot.hasError
              ? PageBody(
                  children: [
                    ErrorNotice(
                      errorMessage(snapshot.error!),
                      onRetry: () => setState(() {
                        future = widget.session.api.request(
                          'GET',
                          '/placement/${widget.sessionId}/review',
                        );
                      }),
                    ),
                  ],
                )
              : const Center(child: CircularProgressIndicator()),
        );
      }
      final data = snapshot.data!, completed = data['status'] == 'COMPLETED';
      final all = (data['items'] as List).cast<Map<Object?, Object?>>();
      final wrong = all.where((e) => e['isCorrect'] == false).toList();
      final items = mistakesOnly ? wrong : all;
      if (items.isEmpty) {
        return FigmaPage(
          title: context.tr('placement.review.title'),
          child: PageBody(
            children: [
              Text(
                context.tr(
                  mistakesOnly
                      ? 'placement.review.noMistakes'
                      : 'placement.review.noSubmissions',
                ),
              ),
              if (mistakesOnly)
                TextButton(
                  onPressed: () => setState(() => mistakesOnly = false),
                  child: Text(context.tr('common.actions.all')),
                ),
            ],
          ),
        );
      }
      final current = position.clamp(0, items.length - 1);
      final item = items[current];
      final options = (item['options'] as List).cast<String>();
      return FigmaPage(
        title: context.tr(
          'placement.review.titleQuestion',
          args: <String, Object?>{
            'current': (item['index'] as int) + 1,
            'total': all.length,
          },
        ),
        bottom: Row(
          children: [
            SizedBox(
              width: 48,
              child: CustomAppButton(
                text: '',
                isSecondary: true,
                borderRadius: AppRadius.tagRadius,
                icon: const FigmaAsset(
                  'review/imgVuesaxLinearArrowLeft1',
                  size: 20,
                ),
                onPressed: () => setState(
                  () => position = (current - 1 + items.length) % items.length,
                ),
              ),
            ),
            AppSpacing.gapW8,
            Expanded(
              child: CustomAppButton(
                key: const Key('nextReview'),
                text: context.tr(
                  mistakesOnly
                      ? 'placement.review.nextWrong'
                      : 'placement.review.nextQuestion',
                ),
                borderRadius: AppRadius.tagRadius,
                onPressed: () =>
                    setState(() => position = (current + 1) % items.length),
              ),
            ),
          ],
        ),
        child: ListView(
          key: ValueKey('review-${item['index']}'),
          padding: AppSpacing.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          children: [
            Row(
              children: [
                _filter(
                  context.tr('common.actions.all'),
                  !mistakesOnly,
                  () => setState(() {
                    mistakesOnly = false;
                    position = 0;
                  }),
                ),
                if (completed) ...[
                  AppSpacing.gapW12,
                  _filter(
                    context.tr(
                      'placement.review.wrongFilter',
                      args: <String, Object?>{'count': wrong.length},
                    ),
                    mistakesOnly,
                    () => setState(() {
                      mistakesOnly = true;
                      position = 0;
                    }),
                  ),
                ],
              ],
            ),
            AppSpacing.gapH12,
            if (item['passage'] is String &&
                (item['passage'] as String).isNotEmpty)
              PassageCard(passage: item['passage'] as String),
            if (item['mediaUrl'] is String)
              AudioControls(
                key: ValueKey('review-audio-${item['index']}'),
                url: Uri.parse(
                  widget.session.api.config.apiBaseUrl,
                ).resolve(item['mediaUrl'] as String).toString(),
              ),
            AppSpacing.gapH32,
            Text(
              item['prompt'] as String,
              style: designText(AppTextSizes.title, weight: FontWeight.w600),
            ),
            AppSpacing.gapH24,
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
            if (completed && item['explanation'] != null)
              Padding(
                padding: AppSpacing.top12,
                child: FigmaCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('placement.review.explanation'),
                        style: designText(
                          AppTextSizes.title,
                          weight: FontWeight.w500,
                        ),
                      ),
                      AppSpacing.gapH16,
                      Text(
                        item['explanation'] as String,
                        style: designText(
                          AppTextSizes.base,
                          color: AppColors.grey800,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            AppSpacing.gapH16,
            Text(
              context.tr(
                completed
                    ? 'placement.review.lockedCompleted'
                    : 'placement.review.lockedInProgress',
              ),
              style: designText(AppTextSizes.sm, color: AppColors.grey800),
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
          minimumSize: const Size(0, 40),
          shape: const StadiumBorder(),
          padding: AppSpacing.horizontal20,
          backgroundColor: selected ? AppColors.primary25 : AppColors.white,
          side: selected ? AppBorders.primarySide : AppBorders.outlineSide,
        ),
        onPressed: onPressed,
        child: Text(
          text,
          style: designText(
            AppTextSizes.base,
            color: selected ? AppColors.primary500 : AppColors.grey900,
          ),
        ),
      );
}
