import 'package:equatable/equatable.dart';

/// Version `majeur.mineur.correctif` (FT-115).
class AppVersion extends Equatable implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  /// `1.2.3`, `v1.2.3`, `1.2.3+4` ; tout le reste → `null`.
  static AppVersion? tryParse(String text) {
    final match = _pattern.firstMatch(text);
    if (match == null) return null;
    final parts = [for (var i = 1; i <= 3; i++) int.tryParse(match[i]!)];
    if (parts.contains(null)) return null;
    return AppVersion(parts[0]!, parts[1]!, parts[2]!);
  }

  static final RegExp _pattern = RegExp(
    r'^v?(\d{1,9})\.(\d{1,9})\.(\d{1,9})(?:\+[0-9A-Za-z.]+)?$',
  );

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator >(AppVersion other) => compareTo(other) > 0;

  bool operator <(AppVersion other) => compareTo(other) < 0;

  @override
  List<Object> get props => [major, minor, patch];

  @override
  String toString() => '$major.$minor.$patch';
}
