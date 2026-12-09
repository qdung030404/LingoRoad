import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_spacing.dart';
import 'curated_vocabulary_photos.dart';

class CuratedPhotoCreditsButton extends StatelessWidget {
  const CuratedPhotoCreditsButton({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context) {
    final Set<String> keys = curatedPhotoKeys(slug);
    if (keys.isEmpty) return const SizedBox.shrink();

    return Center(
      child: TextButton.icon(
        onPressed: () => _showCredits(context, keys),
        icon: const Icon(Icons.info_outline, size: 18),
        label: Text(context.tr('vocabulary.photoCredits.button')),
      ),
    );
  }

  Future<void> _showCredits(BuildContext context, Set<String> keys) {
    final Future<Map<String, dynamic>> credits = rootBundle
        .loadString('assets/vocabulary/photo-credits.json')
        .then((String raw) => jsonDecode(raw) as Map<String, dynamic>);

    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext context) => FractionallySizedBox(
        heightFactor: 0.75,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: AppSpacing.fromLTRB(
                  AppSpacing.s20,
                  0,
                  AppSpacing.s20,
                  AppSpacing.sm,
                ),
                child: Text(
                  context.tr('vocabulary.photoCredits.title'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Padding(
                padding: AppSpacing.horizontal20,
                child: Text(context.tr('vocabulary.photoCredits.subtitle')),
              ),
              Expanded(
                child: FutureBuilder<Map<String, dynamic>>(
                  future: credits,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          context.tr('vocabulary.photoCredits.loadError'),
                        ),
                      );
                    }
                    final Map<String, dynamic>? records = snapshot.data;
                    if (records == null) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return ListView(
                      padding: AppSpacing.all20,
                      children: <Widget>[
                        for (final String key in keys)
                          if (records[key]
                              case final Map<String, dynamic> credit)
                            Padding(
                              padding: AppSpacing.bottom16,
                              child: SelectableText(
                                <String>[
                                  credit['title'] as String,
                                  if ((credit['author'] as String).isNotEmpty)
                                    credit['author'] as String,
                                  credit['license'] as String,
                                  credit['source'] as String,
                                  if ((credit['licenseUrl'] as String)
                                      .isNotEmpty)
                                    credit['licenseUrl'] as String,
                                ].join('\n'),
                              ),
                            ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
