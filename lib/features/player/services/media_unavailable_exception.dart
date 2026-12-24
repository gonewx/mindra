import '../../media/domain/entities/media_item.dart';

/// 素材无法加载：文件已丢失，或文件/链接打不开。
class MediaUnavailableException implements Exception {
  const MediaUnavailableException(
    this.media, {
    this.fileMissing = false,
    this.cause,
  });

  final MediaItem media;
  final bool fileMissing;
  final Object? cause;

  @override
  String toString() =>
      'MediaUnavailableException(${media.id}, fileMissing: $fileMissing, cause: $cause)';
}
