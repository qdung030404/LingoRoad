import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_feedback.dart';
import '../../shared/learning_media_image.dart';
import 'vocabulary_controller.dart';

class VocabularyImageHelper {
  static Future<String?> pickImageFromGallery({
    required BuildContext context,
    required VocabularyController controller,
  }) async {
    try {
      final platform = ImagePickerPlatform.instance;
      final picker = platform is ImagePickerAndroid
          ? (ImagePickerAndroid()..useAndroidPhotoPicker = true)
          : platform;
      final file = await picker.getImageFromSource(
        source: ImageSource.gallery,
        options: const ImagePickerOptions(
          maxWidth: 1280,
          maxHeight: 1280,
          imageQuality: 85,
          requestFullMetadata: false,
        ),
      );
      if (file == null || !context.mounted || !controller.active) return null;

      final url = (await controller.uploadImage(file.path))?.trim();
      if (url == null || url.isEmpty) {
        throw const ApiFailure('Máy chủ chưa trả về đường dẫn ảnh.');
      }
      return controller.active ? url : null;
    } catch (error) {
      if (context.mounted && controller.active) {
        showAppFeedback(context, switch (error) {
          PlatformException(code: 'no_valid_image_uri') =>
            'Không mở được ảnh đã chọn. Hãy chọn lại hoặc chọn ảnh khác.',
          PlatformException(
            code: 'photo_access_denied' || 'photo_access_restricted',
          ) =>
            'Ứng dụng chưa có quyền truy cập ảnh. Hãy kiểm tra quyền trong Cài đặt.',
          PlatformException() => 'Không thể chọn ảnh. Vui lòng thử lại.',
          ApiFailure(status: 413) => 'Ảnh vượt quá 5 MB. Hãy chọn ảnh nhỏ hơn.',
          ApiFailure(:final message) => message,
          _ => 'Không thể tải ảnh lên. Vui lòng thử lại.',
        }, icon: Icons.error_outline_rounded);
      }
      return null;
    }
  }
}

class VocabularyImageField extends StatelessWidget {
  const VocabularyImageField({
    super.key,
    required this.imageUrl,
    required this.semanticLabel,
    required this.onChoose,
    required this.onRemove,
    this.isUploading = false,
  });

  final String? imageUrl;
  final String semanticLabel;
  final VoidCallback? onChoose;
  final VoidCallback? onRemove;
  final bool isUploading;

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl?.trim().isNotEmpty ?? false;

    return Container(
      width: double.infinity,
      padding: AppSpacing.allSm,
      decoration: const BoxDecoration(
        color: AppColors.grey25,
        border: AppBorders.outline,
        borderRadius: AppRadius.cardRadius,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasImage) ...[
            Padding(
              padding: AppSpacing.bottom4,
              child: Text(
                'Ảnh đã chọn',
                style: AppTextStyles.custom(color: AppColors.grey700),
              ),
            ),
            LearningMediaImage(
              imageUrl: imageUrl,
              semanticLabel: semanticLabel,
              width: double.infinity,
              height: 144,
              fit: BoxFit.contain,
              borderRadius: AppRadius.cardSm,
            ),
          ] else
            const Padding(
              padding: AppSpacing.allSm,
              child: Icon(
                Icons.add_photo_alternate_outlined,
                color: AppColors.grey600,
                size: 30,
              ),
            ),
          if (isUploading)
            const Padding(
              padding: AppSpacing.allSm,
              child: Text('Đang tải ảnh lên…'),
            )
          else
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.xs,
              children: [
                TextButton.icon(
                  onPressed: onChoose,
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: Text(hasImage ? 'Đổi ảnh' : 'Chọn ảnh'),
                ),
                if (hasImage)
                  TextButton.icon(
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Gỡ ảnh'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
