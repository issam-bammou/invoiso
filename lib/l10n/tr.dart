import 'package:intl/intl.dart';
import 'package:invoiso/l10n/french_texts.dart';

// Texts that upstream writes in English straight in the code — many of them
// in PDFs, exports and services with no BuildContext for AppLocalizations.
// [tr] returns the French one when the app language is French, else the
// English text itself. New French texts go in [frenchTexts].

/// True when the app language (see applyAppLocale) is French.
bool get isFrenchUi => (Intl.defaultLocale ?? '').startsWith('fr');

/// [english] in the app language; `{0}`, `{1}`… are replaced by [args].
String tr(String english, [List<Object?> args = const []]) =>
    _fill(isFrenchUi ? frenchTexts[english] ?? english : english, args);

/// [text] without accents, for ESC/POS printers: their default code page
/// prints "é" as another character.
String plainAscii(String text) {
  const accents = {
    'à': 'a', 'â': 'a', 'ç': 'c', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'î': 'i', 'ï': 'i', 'ô': 'o', 'û': 'u', 'ù': 'u', 'À': 'A', 'Â': 'A',
    'Ç': 'C', 'É': 'E', 'È': 'E', 'Ê': 'E', '°': 'o', '’': "'",
  };
  return text.split('').map((c) => accents[c] ?? c).join();
}

/// [tr] with [plainAscii] on the text only: [args] (names, amounts) stay as
/// they are.
String trAscii(String english, [List<Object?> args = const []]) =>
    _fill(plainAscii(tr(english)), args);

String _fill(String text, List<Object?> args) => args.isEmpty
    ? text
    : text.replaceAllMapped(RegExp(r'\{(\d+)\}'), (m) {
        final i = int.parse(m.group(1)!);
        return i < args.length ? '${args[i]}' : m.group(0)!;
      });
