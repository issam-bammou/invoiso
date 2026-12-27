// French for the texts that upstream hard-codes in English (lib/l10n/tr.dart).
// Fails when an upstream update brings a text that is not translated yet.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:invoiso/l10n/french_texts.dart';
import 'package:invoiso/l10n/tr.dart';
import 'package:invoiso/utils/amount_in_words.dart';

void main() {
  tearDown(() => Intl.defaultLocale = null);

  test('every tr() text has a French translation', () {
    final call = RegExp(r"\btr(?:Ascii)?\(\s*'((?:[^'\\]|\\.)*)'");
    final missing = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = f.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') || path.contains('/l10n/')) continue;
      for (final m in call.allMatches(f.readAsStringSync())) {
        final raw = m.group(1)!;
        if (raw.contains(r'$')) continue; // built at run time, see below
        final text = raw.replaceAllMapped(RegExp(r'\\(.)'),
            (e) => e.group(1) == 'n' ? '\n' : e.group(1)!);
        if (!frenchTexts.containsKey(text)) missing.add(text);
      }
    }
    expect(missing, isEmpty);
  });

  test('texts built from a document type have a French translation', () {
    const types = [
      'Invoice', 'Quotation', 'Receipt', 'Credit Note', 'Debit Note',
      'Delivery Note',
    ];
    for (final type in types) {
      for (final text in [type, '${type}s', 'Create $type', 'Update $type']) {
        expect(frenchTexts, contains(text));
      }
    }
  });

  test('the French language file translates every key', () {
    Map<String, dynamic> arb(String lang) =>
        jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync());
    final french = arb('fr');
    expect(
        arb('en').keys.where((k) => !k.startsWith('@') && !french.containsKey(k)),
        isEmpty);
  });

  test('tr: English by default, French when the app is in French', () {
    expect(tr('Page {0} of {1}', [1, 2]), 'Page 1 of 2');
    Intl.defaultLocale = 'fr';
    expect(tr('Page {0} of {1}', [1, 2]), 'Page 1 sur 2');
    expect(tr('Refund {0}: {1} on {2}', ['{2}', 'b', 'c']),
        'Remboursement {2} : b le c');
    expect(tr('Not in the list'), 'Not in the list');
    expect(trAscii('Due: {0}', ['é']), 'Echeance : é');
  });

  test('amounts in French words', () {
    const words = {
      0: 'zéro',
      1: 'un',
      21: 'vingt et un',
      70: 'soixante-dix',
      71: 'soixante et onze',
      77: 'soixante-dix-sept',
      80: 'quatre-vingts',
      81: 'quatre-vingt-un',
      91: 'quatre-vingt-onze',
      99: 'quatre-vingt-dix-neuf',
      100: 'cent',
      101: 'cent un',
      200: 'deux cents',
      280: 'deux cent quatre-vingts',
      1000: 'mille',
      1100: 'mille cent',
      2024: 'deux mille vingt-quatre',
      80000: 'quatre-vingt mille',
      200000: 'deux cent mille',
      216000: 'deux cent seize mille',
      1000000: 'un million',
      2300500: 'deux millions trois cent mille cinq cents',
      200000000: 'deux cents millions',
      1000000001: 'un milliard un',
    };
    words.forEach((n, text) => expect(AmountInWords.numberFrench(n), text));
    expect(AmountInWords.numberFrench(-5), 'moins cinq');

    expect(AmountInWords.amount(1110), 'One Thousand One Hundred and Ten Only');
    Intl.defaultLocale = 'fr';
    expect(AmountInWords.amount(215999.6), 'Deux cent seize mille');
  });
}
