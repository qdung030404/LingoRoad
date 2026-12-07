import 'dart:async';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_media_image.dart';
import '../vocabulary/lesson_vocabulary_section.dart';
import 'learning_controller.dart';
import 'learning_pages.dart';
import 'learning_repository.dart';
import 'learning_widgets.dart';
import 'listening_widgets.dart';
import 'practice_widgets.dart';
import 'writing_chrome_widgets.dart';

part 'learning_lesson_intro_widgets.dart';

class LearningLessonIntroPage extends StatefulWidget {
  const LearningLessonIntroPage({
    super.key,
    required this.owner,
    required this.lessonId,
    this.skipStudy = false,
  });
  final LearningController owner;
  final String lessonId;
  final bool skipStudy;
  @override
  State<LearningLessonIntroPage> createState() =>
      _LearningLessonIntroPageState();
}

class _LearningLessonIntroPageState extends State<LearningLessonIntroPage> {
  final ScrollController _scrollController = ScrollController();
  bool _scrolled = false;
  bool opening = false;
  Json _introContent = {};
  LearningLesson? _fetchedLesson;
  late Future<List<Json>> _keyVocabulary = _loadKeyVocabulary();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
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

  LearningLesson? get _catalogueLesson {
    for (final lesson in widget.owner.lessons) {
      if (lesson.id == widget.lessonId) return lesson;
    }
    return null;
  }

  LearningLesson? get _dailyPlanLesson {
    final items = learningItems(widget.owner.daily?.plan?['items']);
    for (final item in items) {
      if (item['lessonId'] != widget.lessonId) continue;
      final title = item['title'] as String?;
      final kind = item['kind'] as String?;
      if (title == null || title.trim().isEmpty || kind == null) continue;
      return LearningLesson({
        'id': widget.lessonId,
        'title': title,
        'kind': kind,
        if (item['cefrLevel'] is String) 'cefrLevel': item['cefrLevel'],
        if (item['level'] is String && item['cefrLevel'] == null)
          'cefrLevel': item['level'],
        if (item['description'] is String) 'description': item['description'],
        if (item['estimatedMinutes'] is num)
          'estimatedMinutes': (item['estimatedMinutes'] as num).toInt(),
        if (item['questionCount'] is num)
          'questionCount': (item['questionCount'] as num).toInt(),
        if (item['coverImageUrl'] is String)
          'coverImageUrl': item['coverImageUrl'],
      });
    }
    return null;
  }

  LearningLesson? get _effectiveLesson =>
      _catalogueLesson ?? _fetchedLesson ?? _dailyPlanLesson;

  Future<List<Json>> _loadKeyVocabulary() async {
    final lesson = await widget.owner.repository.lesson(widget.lessonId);
    final content = lesson['content'] as Json?;
    LearningLesson? parsed;
    if (lesson['title'] is String && lesson['kind'] is String) {
      parsed = LearningLesson(<String, dynamic>{
        ...lesson,
        'id': lesson['id'] ?? widget.lessonId,
      });
    }
    if (mounted && widget.owner.active) {
      setState(() {
        _introContent = content ?? {};
        if (parsed != null) _fetchedLesson = parsed;
      });
    }
    return learningItems(content?['keyVocabulary']);
  }

  @override
  Widget build(BuildContext context) {
    final lesson = _effectiveLesson;
    final isListening = lesson?.kind == 'LISTENING';
    final isReading = lesson?.kind == 'READING';
    final pageTitle = isListening
        ? 'Luyện nghe'
        : isReading
        ? 'Luyện đọc'
        : lesson == null
        ? 'Bài học'
        : learningKindLabel(lesson.kind);
    final rawCover =
        (_introContent['coverImageUrl'] as String?) ?? lesson?.coverImageUrl;
    final coverImageUrl = rawCover != null && rawCover.trim().isNotEmpty
        ? rawCover.trim()
        : null;
    final hasCoverImage = coverImageUrl != null;
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = math.max(
      32.0,
      MediaQuery.paddingOf(context).bottom + 8,
    );
    final canPop = Navigator.of(context).canPop();
    final defaultSource = switch (lesson?.kind) {
      'READING' => 'reading',
      'LISTENING' => 'listening',
      'GRAMMAR' => 'grammar',
      _ => 'general',
    };

    return LookupScope(
      enabled: true,
      vocabulary: widget.owner.vocabulary,
      tutor: widget.owner.aiTutor,
      defaultSource: defaultSource,
      cefr: lesson?.cefrLevel,
      lessonWords: learningItems(_introContent['keyVocabulary']),
      child: Builder(
        builder: (context) => AnnotatedRegion<SystemUiOverlayStyle>(
          value:
              (_scrolled
                      ? SystemUiOverlayStyle.dark
                      : SystemUiOverlayStyle.light)
                  .copyWith(
                    statusBarColor: Colors.transparent,
                    systemNavigationBarColor: AppColors.grey25,
                    systemNavigationBarIconBrightness: Brightness.dark,
                  ),
          child: Scaffold(
            backgroundColor: AppColors.grey25,
            body: Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isNarrow = constraints.maxWidth < 340;
                          final photoHeight =
                              topInset + (isNarrow ? 232.0 : 254.0);
                          final noPhotoHeroHeight =
                              topInset + (isNarrow ? 296.0 : 316.0);

                          return SingleChildScrollView(
                            controller: _scrollController,
                            child: Stack(
                              children: [
                                if (hasCoverImage)
                                  _LessonCoverHeroBackdrop(
                                    imageKey: ValueKey(
                                      isListening
                                          ? 'listening-prep-hero-image'
                                          : 'reading-prep-hero-image',
                                    ),
                                    coverImageUrl: coverImageUrl,
                                    photoHeight: photoHeight,
                                  )
                                else
                                  Positioned(
                                    top: 0,
                                    left: 0,
                                    right: 0,
                                    height: noPhotoHeroHeight,
                                    child: const _LessonFallbackHeroBackdrop(),
                                  ),
                                SafeArea(
                                  bottom: false,
                                  child: Align(
                                    alignment: Alignment.topCenter,
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 560,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          const SizedBox(height: 52),
                                          SizedBox(
                                            height: hasCoverImage
                                                ? (isNarrow ? 104 : 122)
                                                : 16,
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              children: [
                                                if (lesson?.cefrLevel != null &&
                                                    lesson!.cefrLevel!
                                                        .trim()
                                                        .isNotEmpty) ...[
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 3.5,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                        0x2BFFFFFF,
                                                      ),
                                                      borderRadius:
                                                          AppRadius.pill,
                                                      border: Border.all(
                                                        color: const Color(
                                                          0x47FFFFFF,
                                                        ),
                                                      ),
                                                    ),
                                                    child: Text(
                                                      'Trình độ ${lesson.cefrLevel}',
                                                      style: designText(
                                                        11.5,
                                                        weight: FontWeight.w700,
                                                        color: Colors.white,
                                                        height: 1.2,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 10),
                                                ],
                                                Text(
                                                  lesson?.title ?? 'Bài học',
                                                  textAlign: TextAlign.center,
                                                  style:
                                                      designHeading(
                                                        isNarrow ? 21 : 23.5,
                                                        color: Colors.white,
                                                        height: 1.28,
                                                      ).copyWith(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        shadows: const [
                                                          Shadow(
                                                            color: Color(
                                                              0x3D091A10,
                                                            ),
                                                            blurRadius: 10,
                                                            offset: Offset(
                                                              0,
                                                              2,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                ),
                                                if ((isListening ||
                                                        isReading) &&
                                                    lesson!
                                                        .description
                                                        .isNotEmpty) ...[
                                                  const SizedBox(height: 8),
                                                  Text(
                                                    lesson.description,
                                                    textAlign: TextAlign.center,
                                                    style: designText(
                                                      14,
                                                      weight: FontWeight.w500,
                                                      color: const Color(
                                                        0xEBFFFFFF,
                                                      ),
                                                      height: 1.45,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                              16,
                                              20,
                                              16,
                                              16,
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                if (isListening || isReading)
                                                  PracticeLessonFacts(
                                                    lesson: lesson!,
                                                  )
                                                else
                                                  LearningCard(
                                                    gap: 12,
                                                    children: [
                                                      if ((lesson?.description ??
                                                              '')
                                                          .isNotEmpty)
                                                        learningBody(
                                                          lesson!.description,
                                                          size: 14,
                                                        ),
                                                      Text(
                                                        '${lesson?.minutes ?? '—'} phút · ${lesson?.questionCount ?? 5} câu luyện tập',
                                                        style: designText(
                                                          14,
                                                          weight:
                                                              FontWeight.w600,
                                                          color: AppColors
                                                              .primary700,
                                                        ),
                                                      ),
                                                      if (lesson
                                                              ?.json['audioDurationMs']
                                                          case final num ms)
                                                        learningBody(
                                                          'Audio ${(ms / 1000).ceil()} giây',
                                                          size: 14,
                                                        ),
                                                      learningBody(
                                                        'Chọn đáp án rồi bấm Kiểm tra để xem giải thích. Làm đủ câu và bấm Nộp bài để lưu kết quả.',
                                                        size: 14,
                                                      ),
                                                      if (lesson?.kind ==
                                                          'VOCABULARY')
                                                        learningBody(
                                                          'Học 10 từ về gia đình trước phần luyện tập.',
                                                          size: 14,
                                                        ),
                                                      learningBody(
                                                        'Nếu thoát trước khi nộp bài, tiến độ và thời gian lượt này sẽ bị hủy để lần sau làm lại từ đầu.',
                                                        size: 13,
                                                      ),
                                                    ],
                                                  ),
                                                if (lesson == null ||
                                                    lesson.kind == 'READING' ||
                                                    lesson.kind == 'LISTENING')
                                                  FutureBuilder<List<Json>>(
                                                    future: _keyVocabulary,
                                                    builder: (context, snapshot) {
                                                      if (snapshot
                                                              .connectionState !=
                                                          ConnectionState
                                                              .done) {
                                                        return const Padding(
                                                          padding:
                                                              EdgeInsets.only(
                                                                top: 16,
                                                              ),
                                                          child:
                                                              LinearProgressIndicator(),
                                                        );
                                                      }
                                                      if (snapshot.hasError) {
                                                        return Padding(
                                                          padding:
                                                              const EdgeInsets.only(
                                                                top: 16,
                                                              ),
                                                          child: LearningError(
                                                            'Không tải được từ vựng trọng tâm.',
                                                            retry: () => setState(
                                                              () {
                                                                _keyVocabulary =
                                                                    _loadKeyVocabulary();
                                                              },
                                                            ),
                                                          ),
                                                        );
                                                      }
                                                      final items =
                                                          snapshot.data!;
                                                      final preparation =
                                                          _introContent['preparation']
                                                              as Json?;
                                                      if (isListening) {
                                                        final situation =
                                                            (preparation?['situation']
                                                                as String?) ??
                                                            '';
                                                        final objective =
                                                            (preparation?['objective']
                                                                as String?) ??
                                                            '';
                                                        final hasPrep =
                                                            situation
                                                                .isNotEmpty ||
                                                            objective
                                                                .isNotEmpty;
                                                        if (items.isEmpty &&
                                                            !hasPrep) {
                                                          return const SizedBox.shrink();
                                                        }
                                                        return Padding(
                                                          padding:
                                                              const EdgeInsets.only(
                                                                top: 16,
                                                              ),
                                                          child:
                                                              ListeningPreparation(
                                                                preparation:
                                                                    preparation,
                                                                words: items,
                                                                vocabulary: widget
                                                                    .owner
                                                                    .vocabulary,
                                                              ),
                                                        );
                                                      }
                                                      if (items.isEmpty) {
                                                        return const SizedBox.shrink();
                                                      }
                                                      return Padding(
                                                        padding:
                                                            const EdgeInsets.only(
                                                              top: 16,
                                                            ),
                                                        child:
                                                            LessonVocabularySection(
                                                              items: items,
                                                              controller: widget
                                                                  .owner
                                                                  .vocabulary,
                                                              source: 'reading',
                                                            ),
                                                      );
                                                    },
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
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
                          topBarTitle: pageTitle,
                          scrolledTitle: lesson?.title ?? pageTitle,
                          onBack: canPop
                              ? () => Navigator.of(context).pop()
                              : null,
                          onOpenHistory: null,
                          historyCount: 0,
                          disableAnimations: MediaQuery.disableAnimationsOf(
                            context,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(12, 12, 12, bottomInset),
                  child: CustomAppButton(
                    key: const Key('learningStart'),
                    text: isListening
                        ? 'Bắt đầu luyện nghe'
                        : isReading
                        ? 'Bắt đầu luyện đọc'
                        : widget.skipStudy
                        ? (lesson?.state == 'COMPLETED'
                              ? 'Làm lại bài tập'
                              : 'Bắt đầu luyện tập')
                        : lesson?.state == 'COMPLETED'
                        ? 'Học lại'
                        : 'Bắt đầu học',
                    isLoading: opening,
                    onPressed: opening
                        ? null
                        : () async {
                            setState(() => opening = true);
                            await previewPush<void>(
                              context,
                              LearningAttemptPage(
                                owner: widget.owner,
                                lessonId: widget.lessonId,
                                skipStudy: widget.skipStudy,
                              ),
                            );
                            if (context.mounted) Navigator.pop(context);
                          },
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
