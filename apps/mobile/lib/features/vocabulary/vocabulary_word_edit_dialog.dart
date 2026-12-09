import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_feedback.dart';
import '../../shared/figma_widgets.dart';
import 'vocabulary_controller.dart';
import 'vocabulary_image_helper.dart';
import 'vocabulary_models.dart';

part 'vocabulary_word_edit_sections.dart';

class VocabularyWordEditDialog extends StatefulWidget {
  const VocabularyWordEditDialog({
    super.key,
    required this.controller,
    required this.deckId,
    this.word,
  });

  final VocabularyController controller;
  final String deckId;
  final VocabularyWord? word;

  @override
  State<VocabularyWordEditDialog> createState() =>
      _VocabularyWordEditDialogState();
}

class _VocabularyWordEditDialogState extends State<VocabularyWordEditDialog> {
  late final TextEditingController _englishController;
  late final TextEditingController _meaningController;
  late final TextEditingController _exampleController;
  final FocusNode _englishFocusNode = FocusNode();

  String? _selectedPos;
  String? _imageUrl;
  bool _imageManuallyEdited = false;
  bool _isUploadingImage = false;

  bool get _imageActionsDisabled => _busy || _isUploadingImage;
  String? _phonetic;
  String? _translation;
  List<String> _aliases = [];
  List<String> _availablePos = [];
  Map<String, List<Map<String, String?>>> _meaningsByPos = {};

  List<Map<String, String>> _suggestions = [];
  bool _showSuggestions = false;
  bool _isSearching = false;
  bool _isLoadingDict = false;
  Timer? _debounceTimer;

  bool _busy = false;

  static List<String> get _defaultPosList => [
    AppLocalizations.current.tr('vocabulary.pos.noun'),
    AppLocalizations.current.tr('vocabulary.pos.verb'),
    AppLocalizations.current.tr('vocabulary.pos.adjective'),
    AppLocalizations.current.tr('vocabulary.pos.adverb'),
    AppLocalizations.current.tr('vocabulary.pos.preposition'),
    AppLocalizations.current.tr('vocabulary.pos.conjunction'),
    AppLocalizations.current.tr('vocabulary.pos.pronoun'),
    AppLocalizations.current.tr('vocabulary.pos.interjection'),
    AppLocalizations.current.tr('vocabulary.pos.phrase'),
  ];

  @override
  void initState() {
    super.initState();
    final w = widget.word;
    _englishController = TextEditingController(text: w?.english ?? '');
    _meaningController = TextEditingController(text: w?.meaning ?? '');
    _exampleController = TextEditingController(text: w?.field('example') ?? '');

    if (w != null) {
      final pos = w.field('partOfSpeech');
      _selectedPos = pos.isNotEmpty ? pos : null;
      _imageUrl = w.imageUrl;
      final phon = w.field('phonetic');
      _phonetic = phon.isNotEmpty ? phon : null;
      final trans = w.field('translation');
      _translation = trans.isNotEmpty ? trans : null;
      _aliases = (w.json['acceptedAnswers'] as List? ?? [])
          .map((e) => e.toString())
          .toList();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && w.english.trim().isNotEmpty) {
          _loadDictionaryForWord(w.english.trim());
        }
      });
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _englishController.dispose();
    _meaningController.dispose();
    _exampleController.dispose();
    _englishFocusNode.dispose();
    super.dispose();
  }

  void _onEnglishChanged(String text) {
    _debounceTimer?.cancel();
    final query = text.trim();
    if (query.isEmpty) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
        _isSearching = false;
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() => _isSearching = true);
      try {
        final list = await widget.controller.suggestWords(query);
        if (!mounted) return;
        setState(() {
          _suggestions = list;
          _showSuggestions = list.isNotEmpty;
          _isSearching = false;
        });
      } catch (_) {
        if (mounted) setState(() => _isSearching = false);
      }
    });
  }

  Future<void> _selectSuggestion(String word) async {
    _debounceTimer?.cancel();
    _englishController.text = word;
    setState(() {
      _showSuggestions = false;
      _suggestions = [];
      _isSearching = true;
    });

    try {
      final lookup = await widget.controller.lookupWord(word);
      if (!mounted) return;
      if (lookup != null) {
        _phonetic = lookup['phonetic'] as String? ?? _phonetic;
        final available = (lookup['availablePos'] as List?)
            ?.map((e) => e.toString())
            .where((s) => s.isNotEmpty)
            .toList() ?? [];
        _availablePos = available;

        final rawByPos = lookup['meaningsByPos'] as Map? ?? {};
        _meaningsByPos = rawByPos.map((key, value) {
          final items = (value as List?)?.map((item) {
            final map = item as Map? ?? {};
            return {
              'definition': map['definition'] as String? ?? '',
              'example': map['example'] as String?,
            };
          }).toList() ?? [];
          return MapEntry(key.toString(), items);
        });

        if (_availablePos.isNotEmpty) {
          _selectedPos = _availablePos.first;
          final defs = _meaningsByPos[_selectedPos];
          if (defs != null && defs.isNotEmpty) {
            _meaningController.text = defs.first['definition'] ?? '';
            _exampleController.text = defs.first['example'] ?? '';
          }
        } else {
          final meanings = lookup['meanings'] as List?;
          if (meanings != null && meanings.isNotEmpty) {
            final first = meanings.first as Map? ?? {};
            _meaningController.text = first['definition'] as String? ?? '';
            _exampleController.text = first['example'] as String? ?? '';
          }
        }

        final remoteImg = lookup['imageUrl'] as String?;
        if (!_imageManuallyEdited && (remoteImg?.trim().isNotEmpty ?? false)) {
          _imageUrl = remoteImg!.trim();
        }
      }
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _loadDictionaryForWord(String english) async {
    if (mounted) setState(() => _isLoadingDict = true);
    try {
      final lookup = await widget.controller.lookupWord(english);
      if (!mounted || lookup == null) return;

      final available = (lookup['availablePos'] as List?)
          ?.map((e) => e.toString())
          .where((s) => s.isNotEmpty)
          .toList() ?? [];

      final rawByPos = lookup['meaningsByPos'] as Map? ?? {};
      final meaningsMap = rawByPos.map((key, value) {
        final items = (value as List?)?.map((item) {
          final map = item as Map? ?? {};
          return {
            'definition': map['definition'] as String? ?? '',
            'example': map['example'] as String?,
          };
        }).toList() ?? [];
        return MapEntry(key.toString(), items);
      });

      if (!mounted) return;
      setState(() {
        _availablePos = available;
        _meaningsByPos = meaningsMap;
        if (_phonetic == null || _phonetic!.isEmpty) {
          final phon = lookup['phonetic'] as String?;
          if (phon != null && phon.isNotEmpty) _phonetic = phon;
        }
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingDict = false);
    }
  }

  Future<void> _onPosSelected(String pos) async {
    final defs = _meaningsByPos[pos];
    final newDef = (defs != null && defs.isNotEmpty) ? (defs.first['definition'] ?? '') : '';
    final newEx = (defs != null && defs.isNotEmpty) ? (defs.first['example'] ?? '') : '';

    if (newDef.isEmpty || _meaningController.text.trim().isEmpty) {
      setState(() {
        _selectedPos = pos;
        if (newDef.isNotEmpty) {
          _meaningController.text = newDef;
          _exampleController.text = newEx;
        }
      });
      return;
    }

    if (_meaningController.text.trim() == newDef.trim()) {
      setState(() => _selectedPos = pos);
      return;
    }

    final shouldUpdate = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.dialogRadius),
        title: Text(ctx.tr('vocabulary.wordEdit.updateMeaningTitle')),
        content: Text(
          ctx.tr(
            'vocabulary.wordEdit.updateMeaningContent',
            args: <String, Object?>{'pos': pos},
          ),
          style: AppTextStyles.custom(
            fontFamilyName: null,
            fallback: null,
            size: AppTextSizes.base,
            color: AppColors.grey700,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('vocabulary.wordEdit.keepCurrent')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary600),
            child: Text(ctx.tr('vocabulary.wordEdit.update')),
          ),
        ],
      ),
    );

    if (!mounted) return;
    setState(() {
      _selectedPos = pos;
      if (shouldUpdate == true) {
        _meaningController.text = newDef;
        if (newEx.isNotEmpty || _exampleController.text.trim().isEmpty) {
          _exampleController.text = newEx;
        }
      }
    });
  }

  void _openPosPicker() {
    final displayList = _availablePos.isNotEmpty ? _availablePos : _defaultPosList;

    showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.bottomSheetRadius),
      backgroundColor: AppColors.white,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: AppSpacing.vertical16,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: AppSpacing.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  ctx.tr('vocabulary.wordEdit.choosePosTitle'),
                  style: designHeading(AppTextSizes.title, color: AppColors.grey900),
                ),
              ),
              const Divider(),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: displayList.map((pos) {
                    final isSelected = _selectedPos == pos;
                    return ListTile(
                      title: Text(
                        pos,
                        style: AppTextStyles.custom(
                          fontFamilyName: null,
                          fallback: null,
                          size: AppTextSizes.lg,
                          weight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          color: isSelected ? AppColors.primary700 : AppColors.grey900,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check_rounded, color: AppColors.primary600)
                          : null,
                      onTap: () {
                        Navigator.pop(ctx, pos);
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    ).then((pos) {
      if (pos != null && mounted) {
        _onPosSelected(pos);
      }
    });
  }

  Future<void> _pickImage() async {
    if (_imageActionsDisabled) return;
    setState(() => _isUploadingImage = true);
    final result = await VocabularyImageHelper.pickImageFromGallery(
      context: context,
      controller: widget.controller,
    );

    if (!mounted) return;
    setState(() {
      if (result != null) {
        _imageUrl = result;
        _imageManuallyEdited = true;
      }
      _isUploadingImage = false;
    });
  }

  void _removeImage() {
    setState(() {
      _imageUrl = null;
      _imageManuallyEdited = true;
    });
  }

  Future<void> _save() async {
    if (_imageActionsDisabled) return;
    final eng = _englishController.text.trim();
    final mean = _meaningController.text.trim();
    if (eng.isEmpty || mean.isEmpty) {
      showAppFeedback(
        context,
        context.tr('vocabulary.wordEdit.enterEnglishAndMeaning'),
      );
      return;
    }

    setState(() => _busy = true);

    final body = <String, dynamic>{
      'english': eng,
      'meaning': mean,
      'partOfSpeech': (_selectedPos ?? '').trim(),
      'example': _exampleController.text.trim(),
      if (_phonetic != null && _phonetic!.isNotEmpty) 'phonetic': _phonetic,
      if (_translation != null && _translation!.isNotEmpty) 'translation': _translation,
      if (_imageUrl != widget.word?.imageUrl) 'imageUrl': _imageUrl,
      'acceptedAnswers': _aliases,
    };

    try {
      if (widget.word == null) {
        await widget.controller.createWord(widget.deckId, body);
      } else {
        await widget.controller.updateWord(widget.word!, body);
      }
      if (mounted && widget.controller.active) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (mounted) {
        showAppFeedback(
          context,
          widget.controller.message(error),
          icon: Icons.error_outline_rounded,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: AppSpacing.sheetPadding,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.dialogRadius),
      backgroundColor: AppColors.white,
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: AppSpacing.fromLTRB(
            AppSpacing.s20,
            AppSpacing.md,
            AppSpacing.s20,
            AppSpacing.s20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Chỉnh sửa + nút X
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.word == null
                        ? context.tr('vocabulary.deckDetail.addWord')
                        : context.tr('vocabulary.deckDetail.edit'),
                    style: designHeading(AppTextSizes.headline, color: AppColors.grey900),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.grey600),
                    padding: AppSpacing.zero,
                    constraints: const BoxConstraints(),
                    onPressed: _busy ? null : () => Navigator.pop(context, false),
                  ),
                ],
              ),
              AppSpacing.gapH16,

              // Từ tiếng anh
              _buildFieldLabel(context.tr('vocabulary.wordEdit.englishLabel')),
              TextField(
                controller: _englishController,
                focusNode: _englishFocusNode,
                enabled: !_busy,
                style: AppTextStyles.custom(
                  fontFamilyName: null,
                  fallback: null,
                  size: AppTextSizes.lg,
                  color: AppColors.grey900,
                ),
                decoration: InputDecoration(
                  hintText: context.tr('vocabulary.batchAdd.englishHint'),
                  hintStyle: AppTextStyles.custom(
                    fontFamilyName: null,
                    fallback: null,
                    size: AppTextSizes.base,
                    color: AppColors.grey500,
                  ),
                  filled: true,
                  fillColor: AppColors.slate45,
                  contentPadding: AppSpacing.inputPadding,
                  border: const OutlineInputBorder(
                    borderRadius: AppRadius.mdRadius,
                    borderSide: AppBorders.none,
                  ),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: AppRadius.mdRadius,
                    borderSide: AppBorders.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadius.mdRadius,
                    borderSide: AppBorders.side(AppColors.primary500, width: 1.2),
                  ),
                  suffixIcon: _isSearching
                      ? const Padding(
                          padding: AppSpacing.all12,
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : (_englishController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18, color: AppColors.grey600),
                              onPressed: () {
                                _englishController.clear();
                                _onEnglishChanged('');
                              },
                            )
                          : null),
                ),
                onChanged: _onEnglishChanged,
                textInputAction: TextInputAction.search,
                onSubmitted: (text) {
                  final q = text.trim();
                  if (q.isNotEmpty) _selectSuggestion(q);
                },
              ),

              // Autocomplete suggestions
              if (_showSuggestions && _suggestions.isNotEmpty)
                _buildSuggestionsList(),

              AppSpacing.gapH14,

              // Nghĩa tiếng việt
              _buildFieldLabel(context.tr('vocabulary.wordEdit.meaningLabel')),
              TextField(
                controller: _meaningController,
                enabled: !_busy,
                minLines: 1,
                maxLines: 3,
                style: AppTextStyles.custom(
                  fontFamilyName: null,
                  fallback: null,
                  size: AppTextSizes.lg,
                  color: AppColors.grey900,
                ),
                decoration: InputDecoration(
                  hintText: context.tr('vocabulary.batchAdd.meaningHint'),
                  hintStyle: AppTextStyles.custom(
                    fontFamilyName: null,
                    fallback: null,
                    size: AppTextSizes.base,
                    color: AppColors.grey500,
                  ),
                  filled: true,
                  fillColor: AppColors.slate45,
                  contentPadding: AppSpacing.inputPadding,
                  border: const OutlineInputBorder(
                    borderRadius: AppRadius.mdRadius,
                    borderSide: AppBorders.none,
                  ),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: AppRadius.mdRadius,
                    borderSide: AppBorders.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadius.mdRadius,
                    borderSide: AppBorders.side(AppColors.primary500, width: 1.2),
                  ),
                ),
              ),
              AppSpacing.gapH14,

              // Ví dụ ( không bắt buộc )
              _buildFieldLabel(
                context.tr('vocabulary.batchAdd.exampleLabelOptional'),
              ),
              TextField(
                controller: _exampleController,
                enabled: !_busy,
                minLines: 1,
                maxLines: 3,
                style: AppTextStyles.custom(
                  fontFamilyName: null,
                  fallback: null,
                  size: AppTextSizes.lg,
                  color: AppColors.grey900,
                ),
                decoration: InputDecoration(
                  hintText: context.tr('vocabulary.wordEdit.exampleHint'),
                  hintStyle: AppTextStyles.custom(
                    fontFamilyName: null,
                    fallback: null,
                    size: AppTextSizes.base,
                    color: AppColors.grey500,
                  ),
                  filled: true,
                  fillColor: AppColors.slate45,
                  contentPadding: AppSpacing.inputPadding,
                  border: const OutlineInputBorder(
                    borderRadius: AppRadius.mdRadius,
                    borderSide: AppBorders.none,
                  ),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: AppRadius.mdRadius,
                    borderSide: AppBorders.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadius.mdRadius,
                    borderSide: AppBorders.side(AppColors.primary500, width: 1.2),
                  ),
                ),
              ),
              AppSpacing.gapH14,

              // Loại từ
              _buildFieldLabel(context.tr('vocabulary.batchAdd.posLabel')),
              InkWell(
                onTap: (_busy || _isLoadingDict || _isSearching) ? null : _openPosPicker,
                borderRadius: AppRadius.mdRadius,
                child: Container(
                  width: double.infinity,
                  padding: AppSpacing.inputPadding,
                  decoration: const BoxDecoration(
                    color: AppColors.slate45,
                    borderRadius: AppRadius.mdRadius,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isLoadingDict || _isSearching
                              ? context.tr('vocabulary.wordEdit.loadingDictPos')
                              : (_selectedPos != null && _selectedPos!.trim().isNotEmpty
                                  ? _selectedPos!.trim()
                                  : context.tr('vocabulary.wordEdit.choosePosTitle')),
                          style: AppTextStyles.custom(
                            fontFamilyName: null,
                            fallback: null,
                            size: AppTextSizes.lg,
                            color: (_selectedPos != null &&
                                    _selectedPos!.trim().isNotEmpty &&
                                    !_isLoadingDict &&
                                    !_isSearching)
                                ? AppColors.grey900
                                : AppColors.grey500,
                          ),
                        ),
                      ),
                      if (_isLoadingDict || _isSearching)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary500,
                          ),
                        )
                      else
                        const Icon(
                          Icons.keyboard_arrow_down,
                          color: AppColors.grey700,
                          size: 22,
                        ),
                    ],
                  ),
                ),
              ),
              AppSpacing.gapH14,

              // Ảnh ( không bắt buộc )
              _buildFieldLabel(
                context.tr('vocabulary.batchAdd.imageLabelOptional'),
              ),
              VocabularyImageField(
                imageUrl: _imageUrl,
                semanticLabel: context.tr(
                  'vocabulary.image.wordIllustrationSemantic',
                ),
                isUploading: _isUploadingImage,
                onChoose: _imageActionsDisabled ? null : _pickImage,
                onRemove: _imageActionsDisabled ? null : _removeImage,
              ),


              AppSpacing.gapH20,

              // Nút Lưu từ
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.grey900,
                    foregroundColor: AppColors.white,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.buttonRadius,
                    ),
                    elevation: 0,
                  ),
                  onPressed: _imageActionsDisabled ? null : _save,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : Text(
                          context.tr('vocabulary.batchAdd.saveWords'),
                          style: AppTextStyles.custom(
                            fontFamilyName: null,
                            fallback: null,
                            size: AppTextSizes.lg,
                            weight: FontWeight.w600,
                            color: AppColors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
