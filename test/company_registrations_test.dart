import 'package:flutter_test/flutter_test.dart';
import 'package:invoiso/common/common.dart';

void main() {
  test('CompanyRegistration: JSON round trip, max 4, printable rules', () {
    final list = [
      for (var i = 0; i < 6; i++)
        CompanyRegistration(label: 'L$i', value: 'V$i', show: i != 1),
    ];
    final back =
        CompanyRegistration.listFromJson(CompanyRegistration.listToJson(list));
    expect(back.length, CompanyRegistration.max);
    expect(back.map((r) => r.text), ['L0: V0', 'L1: V1', 'L2: V2', 'L3: V3']);
    expect(back.map((r) => r.printable), [true, false, true, true]);

    expect(CompanyRegistration.listFromJson(null), isEmpty);
    expect(CompanyRegistration.listFromJson(''), isEmpty);
    expect(const CompanyRegistration(label: 'CIN', value: ' ').printable, isFalse);
    expect(const CompanyRegistration(label: '', value: 'X').printable, isFalse);
    // The company's ICE comes first and replaces a registration of that name.
    const others = [
      CompanyRegistration(label: 'ice ', value: '1'),
      CompanyRegistration(label: 'RC', value: '2'),
      CompanyRegistration(label: 'CIN', value: '3', show: false),
    ];
    expect(
        CompanyRegistration.printed(' 001234567000089 ', others)
            .map((r) => r.text),
        ['ICE: 001234567000089', 'RC: 2']);
    expect(CompanyRegistration.printed(null, others).map((r) => r.text),
        ['ice : 1', 'RC: 2']);

    // Saved before the show switch existed → printed.
    expect(CompanyRegistration.fromJson({'label': 'IEC', 'value': '123'}).show,
        isTrue);
  });
}
