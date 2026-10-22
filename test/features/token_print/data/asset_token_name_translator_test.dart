import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/data/asset_token_name_translator.dart';

class _Bundle extends CachingAssetBundle {
  _Bundle(this.content);

  final String? content;

  @override
  Future<ByteData> load(String key) async {
    final c = content;
    if (c == null) throw StateError('missing $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(c)));
  }
}

/// FT-075 AC-3 : chargement du dictionnaire, jamais bloquant.
void main() {
  test('AC-3 - loads the terms', () async {
    final t = await loadTokenNameTranslator(
      _Bundle('{"terms": {"trésor": "treasure"}}'),
    );

    expect(t.translate('Trésor'), ['treasure']);
  });

  test('AC-3 - missing or invalid asset: empty dictionary', () async {
    expect((await loadTokenNameTranslator(_Bundle(null))).isEmpty, isTrue);
    expect((await loadTokenNameTranslator(_Bundle('{oops'))).isEmpty, isTrue);
  });
}
