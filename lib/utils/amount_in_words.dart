import 'package:invoiso/l10n/tr.dart';

/// Converts numbers to words using the Indian numbering system
/// (thousand, lakh, crore) — e.g. 1110 -> "One Thousand One Hundred and Ten".
class AmountInWords {
  static const _ones = [
    '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine',
    'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen',
    'Seventeen', 'Eighteen', 'Nineteen',
  ];
  static const _tens = [
    '', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty',
    'Ninety',
  ];

  static String _twoDigits(int n) {
    if (n < 20) return _ones[n];
    final ten = _tens[n ~/ 10];
    final one = n % 10;
    return one == 0 ? ten : '$ten ${_ones[one]}';
  }

  static String _threeDigits(int n) {
    final hundred = n ~/ 100;
    final rest = n % 100;
    if (hundred == 0) return _twoDigits(rest);
    final head = '${_ones[hundred]} Hundred';
    return rest == 0 ? head : '$head and ${_twoDigits(rest)}';
  }

  /// Whole-number to words, Indian grouping (crore/lakh/thousand).
  static String number(int n) {
    if (n == 0) return 'Zero';
    if (n < 0) return 'Minus ${number(-n)}';

    final crore = n ~/ 10000000;
    final lakh = (n ~/ 100000) % 100;
    final thousand = (n ~/ 1000) % 100;
    final hundred = n % 1000;

    final parts = <String>[];
    if (crore > 0) parts.add('${_twoDigits(crore)} Crore');
    if (lakh > 0) parts.add('${_twoDigits(lakh)} Lakh');
    if (thousand > 0) parts.add('${_twoDigits(thousand)} Thousand');
    if (hundred > 0) parts.add(_threeDigits(hundred));
    return parts.join(' ');
  }

  /// Whole-number to words, international grouping (billion/million/thousand).
  static String numberInternational(int n) {
    if (n == 0) return 'Zero';
    if (n < 0) return 'Minus ${numberInternational(-n)}';

    final billion = n ~/ 1000000000;
    final million = (n ~/ 1000000) % 1000;
    final thousand = (n ~/ 1000) % 1000;
    final hundred = n % 1000;

    final parts = <String>[];
    if (billion > 0) parts.add('${_threeDigits(billion)} Billion');
    if (million > 0) parts.add('${_threeDigits(million)} Million');
    if (thousand > 0) parts.add('${_threeDigits(thousand)} Thousand');
    if (hundred > 0) parts.add(_threeDigits(hundred));
    return parts.join(' ');
  }

  static const _frenchUnits = [
    'zéro', 'un', 'deux', 'trois', 'quatre', 'cinq', 'six', 'sept', 'huit',
    'neuf', 'dix', 'onze', 'douze', 'treize', 'quatorze', 'quinze', 'seize',
    'dix-sept', 'dix-huit', 'dix-neuf',
  ];
  static const _frenchTens = [
    '', '', 'vingt', 'trente', 'quarante', 'cinquante', 'soixante',
  ];

  static String _frenchTwoDigits(int n) {
    if (n < 20) return _frenchUnits[n];
    if (n < 70) {
      final ten = _frenchTens[n ~/ 10];
      return switch (n % 10) {
        0 => ten,
        1 => '$ten et un',
        final one => '$ten-${_frenchUnits[one]}',
      };
    }
    if (n == 71) return 'soixante et onze';
    if (n < 80) return 'soixante-${_frenchUnits[n - 60]}';
    return n == 80 ? 'quatre-vingts' : 'quatre-vingt-${_frenchUnits[n - 80]}';
  }

  static String _frenchThreeDigits(int n) {
    final hundred = n ~/ 100;
    final rest = n % 100;
    if (hundred == 0) return _frenchTwoDigits(rest);
    final head = hundred == 1 ? 'cent' : '${_frenchUnits[hundred]} cent';
    if (rest == 0) return hundred == 1 ? head : '${head}s';
    return '$head ${_frenchTwoDigits(rest)}';
  }

  /// Whole number in French words, e.g. 216000 -> "deux cent seize mille".
  static String numberFrench(int n) {
    if (n == 0) return _frenchUnits[0];
    if (n < 0) return 'moins ${numberFrench(-n)}';
    if (n >= 1000000000000) return '$n';

    final billion = n ~/ 1000000000;
    final million = (n ~/ 1000000) % 1000;
    final thousand = (n ~/ 1000) % 1000;
    final rest = n % 1000;
    // "deux cents" and "quatre-vingts" lose their s before "mille".
    final thousands = _frenchThreeDigits(thousand)
        .replaceFirstMapped(RegExp(r'(cent|vingt)s$'), (m) => m.group(1)!);
    return [
      if (billion > 0)
        '${_frenchThreeDigits(billion)} milliard${billion > 1 ? 's' : ''}',
      if (million > 0)
        '${_frenchThreeDigits(million)} million${million > 1 ? 's' : ''}',
      if (thousand > 0) thousand == 1 ? 'mille' : '$thousands mille',
      if (rest > 0) _frenchThreeDigits(rest),
    ].join(' ');
  }

  /// Rounds [value] to the nearest whole unit and renders it in words,
  /// e.g. 1110.0 -> "One Thousand One Hundred and Ten Only".
  /// Uses Indian grouping (lakh/crore) when [indian] is true, else
  /// international grouping (million/billion). In French when the app is.
  static String amount(double value, {String suffix = 'Only', bool indian = true}) {
    if (isFrenchUi) {
      final french = numberFrench(value.round());
      return french[0].toUpperCase() + french.substring(1);
    }
    final words = indian ? number(value.round()) : numberInternational(value.round());
    return suffix.isEmpty ? words : '$words $suffix';
  }
}
