import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../ai_tutor/ai_tutor_controller.dart';
import '../learning/reading_word_lookup_sheet.dart';
import '../vocabulary/vocabulary_controller.dart';
import 'assessment_details.dart';
import 'speaking_repository.dart';
part 'speaking_word_sound_widgets.dart';

void showSpeakingScoringPolicyDialog(
  BuildContext context, {
  required bool isTopic,
  required Map policy,
}) {
  final weights = policy['weights'] as Map? ?? {};
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Cách tính điểm tổng'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isTopic
                  ? 'Điểm phát âm tổng hợp theo tỷ lệ ba tiêu chí bên dưới.'
                  : 'Điểm tổng lingoRoad là tổng điểm của bốn tiêu chí nhân với trọng số bên dưới.',
            ),
            const SizedBox(height: 16),
            for (final entry
                in const {
                  'accuracy': 'Độ chính xác',
                  'fluency': 'Độ trôi chảy',
                  'prosody': 'Ngữ điệu',
                  'completeness': 'Mức độ đọc đủ',
                }.entries.where(
                  (entry) => !isTopic || entry.key != 'completeness',
                ))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(child: Text(entry.value)),
                    const SizedBox(width: 12),
                    Text(
                      '${isTopic ? ((weights[entry.key] as num? ?? 0) / 90 * 100).toStringAsFixed(1) : weights[entry.key]}%',
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Text(
              isTopic
                  ? 'Điểm tổng sẵn sàng khi có đủ ba tiêu chí.'
                  : 'Điểm tổng sẵn sàng khi có đủ bốn tiêu chí.',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Đóng'),
        ),
      ],
    ),
  );
}

void showCompactWordSheet(
  BuildContext context, {
  required Json word,
  required Set<String> issues,
  required bool isIpa,
  required bool inlineDetails,
  required bool useSharedScoreLayout,
  required bool canPlayLocal,
  Future<void> Function(String)? onSample,
  Future<void> Function(num, num)? onWordAudio,
  Future<void> Function()? onSheetClosed,
  Future<void> Function(num, num)? onPlayLocalSegment,
  Future<void> Function()? onStopLocalSegment,
}) {
  final offset = word['offsetMs'], duration = word['durationMs'];
  final wordText = word['word']?.toString() ?? '';
  final phonemes = speakingItems(word['phonemes']);
  final syllables = speakingItems(word['syllables']);
  final issueText = issues
      .where(
        (issue) => !const {
          'UnexpectedBreak',
          'MissingBreak',
          'Monotone',
        }.contains(issue),
      )
      .map((issue) => speakingIssueLabels[issue])
      .join(' · ');
  final wordScore = assessmentScore(word['accuracy']);
  final ipa = isIpa ? phonemes.map((p) => p['phoneme'] ?? '').join() : '';
  final learner = onWordAudio ?? onPlayLocalSegment;
  final wordStart = offset is num && offset.isFinite && offset >= 0
      ? offset
      : null;
  final wordLength = duration is num && duration.isFinite && duration > 0
      ? duration
      : null;
  final canPlayWord =
      learner != null &&
      wordStart != null &&
      wordLength != null &&
      (onWordAudio != null || canPlayLocal);
  final showPlayback = inlineDetails || learner != null || onSample != null;
  final playbackStyle = designText(14, weight: FontWeight.w500);
  final learnerButton = OutlinedButton.icon(
    onPressed: canPlayWord ? () => learner(wordStart, wordLength) : null,
    icon: const FigmaAsset('conversation-review-play.svg', size: 20),
    label: const Text('Giọng của bạn'),
    style: OutlinedButton.styleFrom(
      textStyle: playbackStyle,
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      side: const BorderSide(color: AppColors.grey100),
    ),
  );
  final sampleButton = FilledButton.icon(
    onPressed: onSample == null ? null : () => onSample(wordText),
    icon: const FigmaAsset('conversation-review-sample.svg', size: 20),
    label: const Text('Nghe mẫu'),
    style: FilledButton.styleFrom(
      textStyle: playbackStyle,
      backgroundColor: AppColors.grey900,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: 8),
    ),
  );
  final hostContext = context;
  final inheritedScope = LookupScope.maybeUnlistenedOf(context);
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: false,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.grey900.withValues(alpha: 0.4),
    builder: (context) => SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.all(8),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .8,
        ),
        child: Material(
          color: AppColors.grey5,
          borderRadius: AppRadius.dialogRadius,
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Đóng chi tiết',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        wordText,
                        style: designText(
                          28,
                          weight: FontWeight.w500,
                          height: 1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      wordScore?.toStringAsFixed(1) ?? '—',
                      style: designText(
                        28,
                        weight: FontWeight.w500,
                        height: 1,
                        color: wordScore != null && wordScore >= 80
                            ? AppColors.primary600
                            : scoreColor(wordScore),
                      ),
                    ),
                  ],
                ),
                if (ipa.isNotEmpty)
                  Text(
                    '/$ipa/ · Anh-Mỹ',
                    style: designText(14, color: AppColors.grey800),
                  ),
                if (useSharedScoreLayout && !isIpa && phonemes.isNotEmpty)
                  Text(
                    'Ký hiệu phiên âm cũ (SAPI)',
                    style: designText(12, color: AppColors.grey800),
                  ),
                if (issueText.isNotEmpty)
                  Text(
                    issueText,
                    style: designText(13, color: AppColors.grey800),
                  ),
                if (showPlayback) ...[
                  const SizedBox(height: 18),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final canFit =
                          constraints.maxWidth >= 280 &&
                          MediaQuery.textScalerOf(context).scale(14) <= 18;
                      if (canFit && onSample != null) {
                        return Row(
                          children: [
                            Expanded(child: sampleButton),
                            const SizedBox(width: 8),
                            Expanded(child: learnerButton),
                          ],
                        );
                      }
                      return Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (onSample != null) sampleButton,
                          learnerButton,
                        ],
                      );
                    },
                  ),
                  if (!canPlayWord)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        learner == null
                            ? 'Phiên này không còn bản thu để nghe lại.'
                            : 'Từ này chưa có mốc thời gian để nghe riêng.',
                        style: designText(12, color: AppColors.grey800),
                      ),
                    ),
                ],
                _ConversationWordSounds(
                  word: word,
                  syllables: syllables,
                  phonemes: phonemes,
                  issues: issues,
                  isIpa: isIpa,
                ),
                if (wordText.trim().isNotEmpty &&
                    (inheritedScope?.vocabulary?.active == true ||
                        inheritedScope?.apiClient != null ||
                        inheritedScope?.tutor?.active == true)) ...[
                  const SizedBox(height: 14),
                  _CompactWordQuickMeaningCard(
                    hostContext: hostContext,
                    word: wordText.trim(),
                    ipa: ipa,
                    vocabulary: inheritedScope?.vocabulary,
                    apiClient: inheritedScope?.apiClient,
                    tutor: inheritedScope?.tutor,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  ).whenComplete(() async {
    await onSheetClosed?.call();
    await onStopLocalSegment?.call();
  });
}

void showLegacyWordSheet(
  BuildContext context, {
  required Json word,
  required Set<String> issues,
  required bool isIpa,
  required bool canPlay,
  Future<void> Function(double, double)? onPlaySegment,
}) {
  final offset = word['offsetMs'], duration = word['durationMs'];
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => FractionallySizedBox(
      heightFactor: .85,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    word['word']?.toString() ?? '',
                    style: designHeading(26),
                  ),
                ),
                IconButton(
                  tooltip: 'Đóng chi tiết',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Text(
              assessmentScoreText(word['accuracy']),
              style: designHeading(
                24,
                color: scoreColor(assessmentScore(word['accuracy'])),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              issues.isEmpty
                  ? 'Đã đọc'
                  : issues
                        .map((issue) => speakingIssueLabels[issue])
                        .join(' · '),
              style: designText(14),
            ),
            if (canPlay && onPlaySegment != null)
              OutlinedButton.icon(
                onPressed: () => onPlaySegment(
                  (offset as num).toDouble(),
                  (duration as num).toDouble(),
                ),
                icon: const Icon(Icons.volume_up_outlined),
                label: const Text('Nghe đoạn của từ'),
              ),
            const SizedBox(height: 16),
            Text(
              isIpa ? 'Phiên âm IPA · Anh-Mỹ' : 'Ký hiệu phiên âm cũ (SAPI)',
              style: designText(12, color: AppColors.grey800),
            ),
            const SizedBox(height: 8),
            _detailUnits(
              'Âm tiết',
              speakingItems(word['syllables']),
              'syllable',
              isIpa: isIpa,
            ),
            const SizedBox(height: 16),
            _detailUnits(
              'Âm vị',
              speakingItems(word['phonemes']),
              'phoneme',
              isIpa: isIpa,
            ),
            const SizedBox(height: 16),
            Text('Ngữ điệu', style: designHeading(18)),
            const SizedBox(height: 8),
            Text(
              issues.intersection({
                    'UnexpectedBreak',
                    'MissingBreak',
                    'Monotone',
                  }).isEmpty
                  ? (word['prosody'] is Map &&
                            (word['prosody'] as Map).values.any(
                              (value) => value != null,
                            )
                        ? 'Chưa ghi nhận lỗi ngữ điệu'
                        : 'Chưa có dữ liệu')
                  : issues
                        .intersection({
                          'UnexpectedBreak',
                          'MissingBreak',
                          'Monotone',
                        })
                        .map((issue) => speakingIssueLabels[issue])
                        .join(' · '),
              style: designText(14),
            ),
            if (offset is num && duration is num)
              Text(
                '${(offset / 1000).toStringAsFixed(2)}–${((offset + duration) / 1000).toStringAsFixed(2)} giây',
                style: designText(12, color: AppColors.grey800),
              ),
          ],
        ),
      ),
    ),
  );
}

Widget _detailUnits(
  String title,
  List<Json> units,
  String field, {
  required bool isIpa,
}) => Container(
  width: double.infinity,
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
    color: AppColors.grey0,
    border: Border.all(color: AppColors.grey100),
    borderRadius: AppRadius.cardSm,
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: designHeading(14, color: AppColors.grey800)),
      const SizedBox(height: 8),
      if (units.isEmpty)
        Text(
          'Chưa có dữ liệu',
          style: designText(14, color: AppColors.grey800),
        )
      else
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final unit in units)
              _PronunciationUnit(
                symbol: unit[field]?.toString() ?? '',
                score: assessmentScore(unit['accuracy']),
                isIpa: isIpa,
              ),
          ],
        ),
    ],
  ),
);
