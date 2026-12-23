import 'package:app_do_an/features/auth/password_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Rejects short passwords and missing character groups', () {
    for (final value in [
      '',
      'Ab1!xyz',
      'lowercase1!',
      'UPPERCASE1!',
      'NoDigits!',
      'NoSymbol1',
      'Spaces 1',
      'Ab1!xy😀',
    ]) {
      expect(PasswordPolicy.validate(value), PasswordPolicy.requirements);
    }
  });

  test('Accepts Vietnamese letters and checks the UTF-8 byte limit', () {
    expect(PasswordPolicy.validate('Đường123!'), isNull);
    expect(PasswordPolicy.validate('Abcdef1!'), isNull);
    final limit = 'Aa1!${'đ' * 34}';
    expect(PasswordPolicy.validate(limit), isNull);
    expect(PasswordPolicy.validate('${limit}a'), contains('72 byte'));
  });

  test('Rejects reuse when the current password is available', () {
    expect(
      PasswordPolicy.validate('Current1!', currentPassword: 'Current1!'),
      contains('khác'),
    );
    expect(
      PasswordPolicy.validate('Another2!', currentPassword: 'Current1!'),
      isNull,
    );
  });
}
