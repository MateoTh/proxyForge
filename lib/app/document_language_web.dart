// FT-130 (AC-5) : `document.documentElement.lang` en `dart:js_interop` (SDK,
// aucune dépendance ajoutée). Compilé pour le web seulement (import
// conditionnel de document_language.dart).
import 'dart:js_interop';

@JS('document.documentElement')
external _HtmlElement get _root;

extension type _HtmlElement._(JSObject _) implements JSObject {
  external set lang(String value);
}

void writeDocumentLanguage(String code) => _root.lang = code;
