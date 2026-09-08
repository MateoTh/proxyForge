import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Garde d'architecture (FT-001 AC-9) : le domaine ne dépend ni de Flutter,
/// ni de dart:io, ni de http. Il parle aux I/O via des ports abstraits.
void main() {
  test('AC-9 - Domain has no I/O or Flutter imports', () {
    final domain = Directory('lib/features/forge/domain');
    expect(domain.existsSync(), isTrue, reason: 'domain directory must exist');

    final forbidden = RegExp(
      r'''^\s*import\s+['"](package:flutter/|dart:io|package:http/|package:image/)''',
      multiLine: true,
    );
    final offenders = domain
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => forbidden.hasMatch(f.readAsStringSync()))
        .map((f) => f.path)
        .toList();

    expect(offenders, isEmpty);
  });
}
