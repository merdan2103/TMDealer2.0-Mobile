import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:tmdealer_mobile/features/auth/data/phone_input.dart';

void main() {
  group('Turkmen phone normalization', () {
    for (final value in const [
      '+99363046040',
      '99363046040',
      '63046040',
      '+993 63 046040',
      '993-63-046040',
      '(63) 046040',
    ]) {
      test('normalizes $value', () => expect(normalizeTurkmenPhone(value), '+99363046040'));
    }

    test('rejects another country and malformed values', () {
      for (final value in const ['+99463046040', '0099463046040', '+99399363046040', '6304604', '630460400', '63A46040']) {
        expect(normalizeTurkmenPhone(value), isNull, reason: value);
      }
    });

    test('extracts only the editable local part', () {
      expect(localTurkmenPhone('+99363046040'), '63046040');
      expect(localTurkmenPhone('63046040'), '63046040');
    });
  });

  testWidgets('renders fixed prefix and emits canonical value', (tester) async {
    String value = '';
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: TurkmenPhoneField(onChanged: (next) => value = next))));
    expect(find.text('+993 '), findsOneWidget);
    await tester.enterText(find.byType(TextField), '63046040');
    expect(value, '+99363046040');
  });

  testWidgets('rejects letters in the editable part', (tester) async {
    var invalid = false;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: TurkmenPhoneField(onChanged: (_) {}, onInvalid: () => invalid = true))));
    await tester.enterText(find.byType(TextField), '63A46040');
    expect(invalid, isTrue);
  });
}
