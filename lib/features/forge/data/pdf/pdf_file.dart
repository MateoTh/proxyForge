import 'dart:convert';

/// Écriture bas niveau d'un PDF 1.4 en flux : objets numérotés, flux avec
/// `/Length`, table `xref` classique et `trailer`. Les décalages sont comptés
/// à l'octet ; tout identifiant réservé doit être écrit avant [trailer].
///
/// EN-005 : écrit dans une fonction [add] (un `IOSink.add` en natif, un
/// tampon en mémoire sur le web), plus dans un `IOSink`.
class PdfFile {
  PdfFile(this._add);

  final void Function(List<int> bytes) _add;
  int _offset = 0;
  int _nextId = 1;
  final Map<int, int> _offsets = {};

  /// Réserve un numéro d'objet (l'ordre d'écriture est libre).
  int reserve() => _nextId++;

  void header() {
    _write(latin1.encode('%PDF-1.4\n'));
    // Ligne binaire conventionnelle : signale un fichier non textuel.
    _write(const [0x25, 0xE2, 0xE3, 0xCF, 0xD3, 0x0A]);
  }

  void object(int id, String body) {
    _offsets[id] = _offset;
    _write(latin1.encode('$id 0 obj\n$body\nendobj\n'));
  }

  /// [dict] : entrées du dictionnaire sans `/Length`, éventuellement vide.
  void stream(int id, String dict, List<int> data) {
    _offsets[id] = _offset;
    final entries = dict.isEmpty ? '' : '$dict ';
    _write(
      latin1.encode(
        '$id 0 obj\n<< $entries/Length ${data.length} >>\nstream\n',
      ),
    );
    _write(data);
    _write(latin1.encode('\nendstream\nendobj\n'));
  }

  void trailer(int rootId) {
    final xref = _offset;
    final size = _nextId;
    final b = StringBuffer()
      ..write('xref\n0 $size\n')
      ..write('0000000000 65535 f \n');
    for (var i = 1; i < size; i++) {
      final offset = _offsets[i];
      if (offset == null) throw StateError('objet $i réservé mais non écrit');
      b.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
    }
    b
      ..write('trailer\n<< /Size $size /Root $rootId 0 R >>\n')
      ..write('startxref\n$xref\n%%EOF\n');
    _write(latin1.encode(b.toString()));
  }

  void _write(List<int> bytes) {
    _add(bytes);
    _offset += bytes.length;
  }
}
