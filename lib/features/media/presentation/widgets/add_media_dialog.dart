import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import '../../domain/entities/media_item.dart';
import '../bloc/media_bloc.dart';
import '../bloc/media_event.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/media_category.dart';
import '../../../../core/audio/audio_player.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/storage/media_file_store.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/web_link.dart';

class AddMediaDialog extends StatefulWidget {
  final MediaItem? editingMedia; // 如果不为null，则为编辑模式

  const AddMediaDialog({super.key, this.editingMedia});

  @override
  State<AddMediaDialog> createState() => _AddMediaDialogState();

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => BlocProvider.value(
        value: context.read<MediaBloc>(),
        child: const AddMediaDialog(),
      ),
    );
  }

  static Future<void> showEdit(BuildContext context, MediaItem mediaItem) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => BlocProvider.value(
        value: context.read<MediaBloc>(),
        child: AddMediaDialog(editingMedia: mediaItem),
      ),
    );
  }
}

class _AddMediaDialogState extends State<AddMediaDialog> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _urlController = TextEditingController();
  final _thumbnailController = TextEditingController();
  final _durationController = TextEditingController();
  MediaCategory? _selectedCategory;
  bool _isFromFile = true;
  String? _selectedFilePath;
  String? _selectedFileName;
  Uint8List? _selectedFileBytes;
  bool _isLoadingDuration = false;
  bool _isCheckingLink = false;
  bool _isSourceMissing = false; // 编辑模式下，原文件已丢失

  List<MediaCategory> get _categories {
    return MediaCategoryExtension.defaultCategories;
  }

  bool get _isEditMode => widget.editingMedia != null;

  @override
  void initState() {
    super.initState();
    // 延迟初始化以确保context可用
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          if (_selectedCategory == null && _categories.isNotEmpty) {
            _selectedCategory = _categories.first;
          }
        });

        if (_isEditMode) {
          _initializeForEdit();
        }
      }
    });
  }

  void _initializeForEdit() {
    final media = widget.editingMedia!;
    _titleController.text = media.title;
    _descriptionController.text = media.description ?? '';
    _thumbnailController.text = media.thumbnailPath ?? '';
    _durationController.text = media.duration.toString();
    _selectedCategory = media.category;

    // 编辑模式下，如果有sourceUrl则显示为URL模式，否则为文件模式
    if (media.sourceUrl != null && media.sourceUrl!.isNotEmpty) {
      _isFromFile = false;
      _urlController.text = media.sourceUrl!;
    } else {
      _isFromFile = true;
      _selectedFilePath = media.filePath;
      _selectedFileName = media.filePath.split('/').last;
      _checkSourceFile(media);
    }
  }

  /// 原文件丢失时，在编辑界面提供重新选择文件的入口
  Future<void> _checkSourceFile(MediaItem media) async {
    if (kIsWeb) return;
    final path = await MediaFileStore.instance.locate(media.id, media.filePath);
    if (path != null || !mounted) return;
    setState(() {
      _isSourceMissing = true;
      _selectedFilePath = null;
      _selectedFileName = null;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _urlController.dispose();
    _thumbnailController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    // 选中项和主按钮上的文字：深色主题的底色较浅，配深色字
    final onAccent = isDark ? AppTheme.darkOnPrimary : Colors.white;
    final l10n = AppLocalizations.of(context)!;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.9,
          maxHeight: MediaQuery.of(context).size.height * 0.60,
          minWidth: 320, // 最小宽度确保内容不会过于拥挤
        ),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2A3441) : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF2A3441)
                    : theme.colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _isEditMode
                          ? l10n.dialogEditMediaTitle
                          : l10n.dialogAddMediaTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: isDark
                            ? const Color(0xFF32B8C6)
                            : theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: isDark
                          ? Colors.white
                          : theme.colorScheme.onSurface,
                    ),
                    onPressed: () => Navigator.pop(context),
                    style: IconButton.styleFrom(shape: const CircleBorder()),
                  ),
                ],
              ),
            ),

            // Content area with scroll
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // const SizedBox(height: 20),

                    // Add source selection header (隐藏在编辑模式下)
                    if (!_isEditMode) ...[
                      Text(
                        l10n.dialogAddMethod,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: isDark
                              ? Colors.white
                              : theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Source Selection
                      Container(
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1E2329)
                              : theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => setState(() => _isFromFile = true),
                                borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(12),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                    horizontal: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _isFromFile
                                        ? (isDark
                                              ? const Color(0xFF32B8C6)
                                              : theme.colorScheme.primary)
                                        : Colors.transparent,
                                    borderRadius: const BorderRadius.horizontal(
                                      left: Radius.circular(12),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.file_upload_outlined,
                                        color: _isFromFile
                                            ? onAccent
                                            : (isDark
                                                  ? Colors.white70
                                                  : theme
                                                        .colorScheme
                                                        .onSurface),
                                        size: 20,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          l10n.dialogLocalImport,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                color: _isFromFile
                                                    ? onAccent
                                                    : (isDark
                                                          ? Colors.white70
                                                          : theme
                                                                .colorScheme
                                                                .onSurface),
                                                fontWeight: FontWeight.w500,
                                              ),
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 48,
                              color: isDark
                                  ? const Color(0xFF3A3F47)
                                  : theme.colorScheme.outline.withValues(
                                      alpha: 0.3,
                                    ),
                            ),
                            Expanded(
                              child: InkWell(
                                onTap: () =>
                                    setState(() => _isFromFile = false),
                                borderRadius: const BorderRadius.horizontal(
                                  right: Radius.circular(12),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                    horizontal: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: !_isFromFile
                                        ? (isDark
                                              ? const Color(0xFF32B8C6)
                                              : theme.colorScheme.primary)
                                        : Colors.transparent,
                                    borderRadius: const BorderRadius.horizontal(
                                      right: Radius.circular(12),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.link,
                                        color: !_isFromFile
                                            ? onAccent
                                            : (isDark
                                                  ? Colors.white70
                                                  : theme
                                                        .colorScheme
                                                        .onSurface),
                                        size: 20,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          l10n.dialogNetworkLink,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                color: !_isFromFile
                                                    ? onAccent
                                                    : (isDark
                                                          ? Colors.white70
                                                          : theme
                                                                .colorScheme
                                                                .onSurface),
                                                fontWeight: FontWeight.w500,
                                              ),
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // File/URL Input (编辑模式下隐藏，除非原文件已丢失)
                    if (_isSourceMissing || (!_isEditMode && _isFromFile)) ...[
                      if (_isSourceMissing) ...[
                        Text(
                          l10n.dialogFileMissingHint,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      OutlinedButton.icon(
                        onPressed: _pickFile,
                        icon: const Icon(Icons.folder_open),
                        label: Text(l10n.dialogSelectFile),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 56),
                          side: BorderSide(
                            color: isDark
                                ? const Color(0xFF3A3F47)
                                : theme.colorScheme.primary,
                          ),
                          foregroundColor: isDark
                              ? Colors.white70
                              : theme.colorScheme.primary,
                          backgroundColor: isDark
                              ? const Color(0xFF1E2329)
                              : Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      if (_selectedFileName != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF32B8C6).withValues(alpha: 0.1)
                                : theme.colorScheme.primary.withValues(
                                    alpha: 0.1,
                                  ),
                            border: Border.all(
                              color: isDark
                                  ? const Color(
                                      0xFF32B8C6,
                                    ).withValues(alpha: 0.3)
                                  : theme.colorScheme.primary.withValues(
                                      alpha: 0.3,
                                    ),
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.audio_file_outlined,
                                color: isDark
                                    ? const Color(0xFF32B8C6)
                                    : theme.colorScheme.primary,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.dialogFileSelected,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: isDark
                                                ? const Color(0xFF32B8C6)
                                                : theme.colorScheme.primary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _selectedFileName!,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: isDark
                                                ? Colors.white
                                                : theme.colorScheme.onSurface,
                                          ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.close,
                                  color: isDark
                                      ? Colors.white70
                                      : theme.colorScheme.onSurface,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _selectedFileName = null;
                                    _selectedFilePath = null;
                                    _selectedFileBytes = null;
                                  });
                                },
                                style: IconButton.styleFrom(
                                  backgroundColor: isDark
                                      ? const Color(0xFF1E2329)
                                      : theme.colorScheme.surface,
                                  shape: const CircleBorder(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ] else if (!_isFromFile)
                      TextField(
                        controller: _urlController,
                        style: TextStyle(
                          color: isDark
                              ? Colors.white
                              : theme.colorScheme.onSurface,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.dialogMediaLink,
                          labelStyle: TextStyle(
                            color: isDark
                                ? Colors.white70
                                : theme.colorScheme.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                          ),
                          hintText: l10n.dialogMediaLinkHint,
                          hintStyle: TextStyle(
                            color: isDark
                                ? Colors.white54
                                : theme.colorScheme.onSurface.withValues(
                                    alpha: 0.6,
                                  ),
                          ),
                          filled: true,
                          fillColor: isDark
                              ? const Color(0xFF1E2329)
                              : theme.colorScheme.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: isDark
                                  ? const Color(0xFF3A3F47)
                                  : theme.colorScheme.outline,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: isDark
                                  ? const Color(0xFF3A3F47)
                                  : theme.colorScheme.outline,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: isDark
                                  ? const Color(0xFF32B8C6)
                                  : theme.colorScheme.primary,
                            ),
                          ),
                          prefixIcon: Icon(
                            Icons.link,
                            color: isDark
                                ? Colors.white70
                                : theme.colorScheme.onSurface,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                      ),
                    // const SizedBox(height: 20),

                    // Title
                    Text(
                      l10n.dialogTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: isDark
                            ? Colors.white
                            : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _titleController,
                      style: TextStyle(
                        color: isDark
                            ? Colors.white
                            : theme.colorScheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.dialogTitleHint,
                        hintStyle: TextStyle(
                          color: isDark
                              ? Colors.white54
                              : theme.colorScheme.onSurface.withValues(
                                  alpha: 0.6,
                                ),
                        ),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF1E2329)
                            : theme.colorScheme.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark
                                ? const Color(0xFF3A3F47)
                                : theme.colorScheme.outline,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark
                                ? const Color(0xFF3A3F47)
                                : theme.colorScheme.outline,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark
                                ? const Color(0xFF32B8C6)
                                : theme.colorScheme.primary,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Duration
                    Text(
                      l10n.dialogDuration,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: isDark
                            ? Colors.white
                            : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      enabled: !_isLoadingDuration,
                      style: TextStyle(
                        color: isDark
                            ? Colors.white
                            : theme.colorScheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText: _isLoadingDuration
                            ? l10n.dialogDurationLoading
                            : l10n.dialogDurationHint,
                        hintStyle: TextStyle(
                          color: isDark
                              ? Colors.white54
                              : theme.colorScheme.onSurface.withValues(
                                  alpha: 0.6,
                                ),
                        ),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF1E2329)
                            : theme.colorScheme.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark
                                ? const Color(0xFF3A3F47)
                                : theme.colorScheme.outline,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark
                                ? const Color(0xFF3A3F47)
                                : theme.colorScheme.outline,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark
                                ? const Color(0xFF32B8C6)
                                : theme.colorScheme.primary,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        suffixIcon: _isLoadingDuration
                            ? const Padding(
                                padding: EdgeInsets.all(12.0),
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Category
                    Text(
                      l10n.dialogCategory,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: isDark
                            ? Colors.white
                            : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E2329)
                            : theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF3A3F47)
                              : theme.colorScheme.outline,
                        ),
                      ),
                      child: DropdownButtonFormField<MediaCategory>(
                        value: _selectedCategory,
                        style: TextStyle(
                          color: isDark
                              ? Colors.white
                              : theme.colorScheme.onSurface,
                        ),
                        dropdownColor: isDark ? const Color(0xFF2A3441) : null,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                        items: _categories.map((category) {
                          return DropdownMenuItem(
                            value: category,
                            child: Text(
                              category.getDisplayName(context),
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white
                                    : theme.colorScheme.onSurface,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedCategory = value!;
                          });
                        },
                        icon: Icon(
                          Icons.keyboard_arrow_down,
                          color: isDark
                              ? Colors.white70
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Description
                    Text(
                      l10n.dialogDescription,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: isDark
                            ? Colors.white
                            : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _descriptionController,
                      style: TextStyle(
                        color: isDark
                            ? Colors.white
                            : theme.colorScheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.dialogDescriptionHint,
                        hintStyle: TextStyle(
                          color: isDark
                              ? Colors.white54
                              : theme.colorScheme.onSurface.withValues(
                                  alpha: 0.6,
                                ),
                        ),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF1E2329)
                            : theme.colorScheme.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark
                                ? const Color(0xFF3A3F47)
                                : theme.colorScheme.outline,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark
                                ? const Color(0xFF3A3F47)
                                : theme.colorScheme.outline,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark
                                ? const Color(0xFF32B8C6)
                                : theme.colorScheme.primary,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        alignLabelWithHint: true,
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),

                    // Thumbnail URL
                    Text(
                      l10n.dialogThumbnail,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: isDark
                            ? Colors.white
                            : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _thumbnailController,
                      style: TextStyle(
                        color: isDark
                            ? Colors.white
                            : theme.colorScheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.dialogThumbnailHint,
                        hintStyle: TextStyle(
                          color: isDark
                              ? Colors.white54
                              : theme.colorScheme.onSurface.withValues(
                                  alpha: 0.6,
                                ),
                        ),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF1E2329)
                            : theme.colorScheme.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark
                                ? const Color(0xFF3A3F47)
                                : theme.colorScheme.outline,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark
                                ? const Color(0xFF3A3F47)
                                : theme.colorScheme.outline,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark
                                ? const Color(0xFF32B8C6)
                                : theme.colorScheme.primary,
                          ),
                        ),
                        prefixIcon: Icon(
                          Icons.image,
                          color: isDark
                              ? Colors.white70
                              : theme.colorScheme.onSurface,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // Fixed Actions at bottom
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF2A3441)
                    : theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? const Color(0xFF3A3F47)
                        : theme.colorScheme.outline.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        side: BorderSide(
                          color: isDark
                              ? const Color(0xFF3A3F47)
                              : theme.colorScheme.outline,
                        ),
                        foregroundColor: isDark
                            ? Colors.white70
                            : theme.colorScheme.onSurface,
                        backgroundColor: isDark
                            ? const Color(0xFF1E2329)
                            : Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isCheckingLink
                          ? null
                          : (_isEditMode ? _updateMedia : _addMedia),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        backgroundColor: isDark
                            ? const Color(0xFF32B8C6)
                            : theme.colorScheme.primary,
                        foregroundColor: onAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _isCheckingLink
                            ? l10n.dialogCheckingLink
                            : _isEditMode
                            ? l10n.dialogUpdate
                            : l10n.dialogSave,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _pickFile() async {
    final l10n = AppLocalizations.of(context)!;

    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: AppConstants.supportedAudioFormats,
      );

      if (file != null) {
        final webFileBytes = kIsWeb ? await file.readAsBytes() : null;
        setState(() {
          if (!_isEditMode) {
            _titleController.text = file.name.split('.').first;
          }
          _selectedFileName = file.name;
          _isLoadingDuration = true;

          if (kIsWeb) {
            // On web, use file bytes and a placeholder path
            _selectedFileBytes = webFileBytes;
            _selectedFilePath = 'web://files/${file.name}';
            debugPrint(
              'Web file selected: ${file.name}, bytes: ${webFileBytes?.length ?? 0}',
            );
          } else {
            // On other platforms, use the actual file path
            _selectedFilePath = file.path;
            debugPrint('Desktop file selected: ${file.path}');
          }
        });

        // Try to get duration automatically
        await _getDurationFromFile();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.dialogFileSelectedSuccess(file.name)),
              backgroundColor: Theme.of(context).colorScheme.primary,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.dialogFileSelectionFailed(e.toString())),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  Future<void> _getDurationFromFile() async {
    if (_selectedFilePath == null) return;

    try {
      setState(() {
        _isLoadingDuration = true;
      });

      Duration? duration;

      if (kIsWeb) {
        // For web, try to get duration using HTML5 Audio/Video
        duration = await _getWebDuration();
      } else {
        // For desktop/mobile platforms
        duration = await MindraAudioPlayer.getMediaDuration(_selectedFilePath!);
      }

      if (mounted) {
        setState(() {
          _isLoadingDuration = false;
          if (duration != null) {
            _durationController.text = duration.inSeconds.toString();
            debugPrint('Auto-detected duration: ${duration.inSeconds} seconds');
          }
        });
      }
    } catch (e) {
      debugPrint('Failed to get duration automatically: $e');
      if (mounted) {
        setState(() {
          _isLoadingDuration = false;
        });
      }
    }
  }

  Future<Duration?> _getWebDuration() async {
    if (!kIsWeb || _selectedFileBytes == null) return null;

    try {
      // Skip web duration detection for now
      // This would require creating a blob URL and using HTML5 Audio/Video
      debugPrint('Web platform: Duration detection not implemented yet');
      return null;
    } catch (e) {
      debugPrint('Failed to get web duration: $e');
      return null;
    }
  }

  Future<void> _addMedia() async {
    final l10n = AppLocalizations.of(context)!;

    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.dialogTitleRequired),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    if (_isFromFile && _selectedFilePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.dialogFileRequired),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    if (!_isFromFile && _urlController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.dialogUrlRequired),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    // Parse duration from input
    int duration = 0;
    if (_durationController.text.isNotEmpty) {
      try {
        duration = int.parse(_durationController.text);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.dialogDurationInvalid),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        return;
      }
    }

    final cover = _readCover();
    if (cover == null) return;

    final String filePath;
    if (_isFromFile) {
      filePath = _selectedFilePath!;
      // 部分系统的文件选择器不按扩展名过滤，本地文件也要检查
      if (_isVideo(_selectedFileName ?? filePath)) {
        _showError(l10n.dialogVideoNotSupported);
        return;
      }
    } else {
      final link = await _checkLink();
      if (link == null || !mounted) return;
      filePath = link.url;
      if (duration == 0) duration = link.duration?.inSeconds ?? 0;
    }

    // Add media item using BLoC
    debugPrint(
      'Adding media item - Title: ${_titleController.text}, FilePath: $filePath, Duration: $duration, FileBytes: ${kIsWeb && _isFromFile ? _selectedFileBytes?.length ?? 0 : 'N/A'}',
    );

    context.read<MediaBloc>().add(
      AddMediaItem(
        title: _titleController.text,
        description: _descriptionController.text.isEmpty
            ? null
            : _descriptionController.text,
        filePath: filePath,
        category: _selectedCategory!,
        sourceUrl: _isFromFile ? null : filePath,
        thumbnailPath: cover.isEmpty ? null : cover,
        type: MediaType.audio,
        duration: duration,
        fileBytes: kIsWeb && _isFromFile
            ? _selectedFileBytes
            : null, // Pass file bytes for web
      ),
    );

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.dialogMaterialAdded),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // 播放页只能放出视频的声音，所以不再接受视频
  static bool _isVideo(String path) => const [
    'mp4',
    'mov',
    'avi',
    'mkv',
    'webm',
  ].contains(path.split(RegExp('[?#]')).first.split('.').last.toLowerCase());

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  /// 封面网址，没填时为空字符串；填得不对时提示并返回 null
  String? _readCover() {
    final text = _thumbnailController.text.trim();
    // 没改过的旧值原样保留
    if (text.isEmpty || text == widget.editingMedia?.thumbnailPath) return text;
    final cover = normalizeWebLink(text);
    if (cover == null) {
      _showError(AppLocalizations.of(context)!.dialogCoverInvalid);
    }
    return cover;
  }

  /// 检查素材链接能否播放，不能时提示并返回 null
  Future<({String url, Duration? duration})?> _checkLink() async {
    final l10n = AppLocalizations.of(context)!;
    final url = normalizeWebLink(_urlController.text);
    if (url == null) {
      _showError(l10n.dialogLinkInvalid);
      return null;
    }
    if (_isVideo(url)) {
      _showError(l10n.dialogVideoNotSupported);
      return null;
    }
    setState(() => _isCheckingLink = true);
    try {
      return (url: url, duration: await MindraAudioPlayer.probe(url));
    } catch (e) {
      debugPrint('Link is not playable: $e');
      if (mounted) {
        _showError(
          url.startsWith('http://')
              ? l10n.dialogLinkNeedsHttps
              : l10n.dialogLinkUnplayable,
        );
      }
      return null;
    } finally {
      if (mounted) setState(() => _isCheckingLink = false);
    }
  }

  Future<void> _updateMedia() async {
    final l10n = AppLocalizations.of(context)!;

    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.dialogTitleRequired),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    // Parse duration from input
    int duration =
        widget.editingMedia!.duration; // Keep existing duration as default
    if (_durationController.text.isNotEmpty) {
      try {
        duration = int.parse(_durationController.text);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.dialogDurationInvalid),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        return;
      }
    }

    final replacement = _isSourceMissing ? _selectedFilePath : null;
    if (replacement != null && _isVideo(_selectedFileName ?? replacement)) {
      _showError(l10n.dialogVideoNotSupported);
      return;
    }
    final cover = _readCover();
    if (cover == null) return;

    String? newUrl;
    if (!_isFromFile &&
        _urlController.text.trim() != widget.editingMedia!.sourceUrl) {
      final link = await _checkLink();
      if (link == null || !mounted) return;
      newUrl = link.url;
      // 换了内容，旧时长不再适用
      duration = link.duration?.inSeconds ?? duration;
    }
    final updatedMedia = widget.editingMedia!.copyWith(
      type: replacement == null ? null : MediaType.audio,
      title: _titleController.text,
      description: _descriptionController.text.isEmpty
          ? null
          : _descriptionController.text,
      category: _selectedCategory!,
      thumbnailPath: cover,
      filePath: newUrl,
      sourceUrl: newUrl,
      duration: duration,
    );

    // Update media item using BLoC
    context.read<MediaBloc>().add(
      UpdateMediaItem(updatedMedia, replacementFilePath: replacement),
    );

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.dialogMediaUpdated),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
