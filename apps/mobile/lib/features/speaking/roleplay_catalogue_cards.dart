part of 'roleplay_pages.dart';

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

