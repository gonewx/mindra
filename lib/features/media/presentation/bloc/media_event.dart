import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import '../../domain/entities/media_item.dart';
import '../../../../core/constants/media_category.dart';

abstract class MediaEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadMediaItems extends MediaEvent {}

class LoadMediaItemsByCategory extends MediaEvent {
  static const all = '全部';
  static const favorites = '收藏';

  /// 分类的枚举名，或 [all]、[favorites]
  final String category;

  LoadMediaItemsByCategory(this.category);

  @override
  List<Object?> get props => [category];
}

class AddMediaItem extends MediaEvent {
  final String title;
  final String? description;
  final String filePath;
  final MediaCategory category;
  final String? sourceUrl;
  final String? thumbnailPath;
  final MediaType type;
  final int duration;
  final Uint8List? fileBytes; // For web platform file bytes

  AddMediaItem({
    required this.title,
    this.description,
    required this.filePath,
    required this.category,
    this.sourceUrl,
    this.thumbnailPath,
    required this.type,
    required this.duration,
    this.fileBytes,
  });

  @override
  List<Object?> get props => [
    title,
    description,
    filePath,
    category,
    sourceUrl,
    thumbnailPath,
    type,
    duration,
    fileBytes,
  ];
}

class UpdateMediaItem extends MediaEvent {
  final MediaItem mediaItem;

  /// 原文件丢失后重新选择的文件
  final String? replacementFilePath;

  UpdateMediaItem(this.mediaItem, {this.replacementFilePath});

  @override
  List<Object?> get props => [mediaItem, replacementFilePath];
}

class ToggleFavorite extends MediaEvent {
  final String id;
  final bool isFavorite;

  ToggleFavorite(this.id, this.isFavorite);

  @override
  List<Object?> get props => [id, isFavorite];
}

class DeleteMediaItem extends MediaEvent {
  final String id;

  DeleteMediaItem(this.id);

  @override
  List<Object?> get props => [id];
}
