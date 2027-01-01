import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/core/bengali_digits.dart';

void main() {
  test('Bengali digits normalize to ASCII and leading zeros are stripped', () {
    expect(normalizeRoll('০০১২'), '12');
    expect(normalizeRoll('১০৫'), '105');
    expect(normalizeRoll('0'), '0');
    expect(normalizeRoll(' ৯ '), '9');
  });
}
