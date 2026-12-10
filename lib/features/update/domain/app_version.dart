import 'package:equatable/equatable.dart';

/// Version `majeur.mineur.correctif` (FT-115).
class AppVersion extends Equatable implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  /// `1.2.3`, `v1.2.3`, `1.2.3+4` ; tout le reste → `null`.
  static AppVersion? tryParse(String text) => throw UnimplementedError();

  @override
  int compareTo(AppVersion other) => throw UnimplementedError();

  bool operator >(AppVersion other) => compareTo(other) > 0;

  @override
  List<Object> get props => [major, minor, patch];

  @override
  String toString() => '$major.$minor.$patch';
}
