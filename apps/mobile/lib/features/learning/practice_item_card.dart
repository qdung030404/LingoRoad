import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_media_image.dart';

enum PracticeItemStatus { notStarted, inProgress, complete }

const int kPracticePageSize = 5;
const int kPracticeThumbnailCacheWidth = 204;
const double kPracticeLoadMoreScrollThreshold = 200.0;

class PracticeItemCard extends StatelessWidget {
  const PracticeItemCard({
    super.key,
    this.inkKey,
    required this.title,
    this.description,
    this.imageUrl,
    this.fallbackIcon = Icons.image_outlined,
    required this.pills,
    required this.status,
    required this.onTap,
  });

  final Key? inkKey;
  final String title;
  final String? description;
  final String? imageUrl;
  final IconData fallbackIcon;
  final List<Widget> pills;
  final PracticeItemStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasDescription =
        description != null && description!.trim().isNotEmpty;

    return Material(
      color: AppColors.grey5,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardRadius,
        side: const BorderSide(color: AppColors.grey100),
      ),
      child: InkWell(
        key: inkKey,
        borderRadius: AppRadius.cardRadius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LearningMediaImage(
                    imageUrl: imageUrl,
                    width: 68,
                    height: 68,
                    cacheWidth: kPracticeThumbnailCacheWidth,
                    borderRadius: BorderRadius.circular(12),
                    semanticLabel: title,
                    fallbackIcon: fallbackIcon,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: designHeading(20, height: 1.2),
                        ),
                        if (hasDescription) ...[
                          const SizedBox(height: 8),
                          Text(
                            description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              15,
                              color: AppColors.grey800,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Wrap(spacing: 8, runSpacing: 8, children: pills),
                  ),
                  const SizedBox(width: 8),
                  if (status == PracticeItemStatus.complete)
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primary600,
                          width: 2.4,
                        ),
                      ),
                      child: CustomPaint(painter: _PracticeBoldCheckPainter()),
                    )
                  else
                    FigmaAsset(
                      'practice/imgFrame${status == PracticeItemStatus.inProgress ? 75 : 76}',
                      size: 28,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PracticeBoldCheckPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary600
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * 0.28, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.72, size.height * 0.35);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
