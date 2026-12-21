import 'document_language_stub.dart'
    if (dart.library.js_interop) 'document_language_web.dart'
    as impl;

/// FT-130 (AC-5) : écrit la langue affichée dans l'attribut `lang` de
/// `<html>` (lecteurs d'écran, traduction du navigateur). Sans effet hors du
/// navigateur.
void writeDocumentLanguage(String code) => impl.writeDocumentLanguage(code);
