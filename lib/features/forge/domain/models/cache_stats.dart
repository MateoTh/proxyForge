import 'package:equatable/equatable.dart';

class CacheStats extends Equatable {
  const CacheStats({
    required this.path,
    required this.bytes,
    required this.imageCount,
  });

  final String path;
  final int bytes;
  final int imageCount;

  @override
  List<Object?> get props => [path, bytes, imageCount];
}
