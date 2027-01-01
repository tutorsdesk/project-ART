import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/qr/td1_payload.dart';

void main() {
  test('payload round-trips through encode and tryParse', () {
    const Td1Payload original =
        Td1Payload(paperToken: 'Ab12_x-9', total: 30, set: 2);
    expect(original.encode(), 'td1:Ab12_x-9:30:2');
    expect(Td1Payload.tryParse(original.encode()), original);
  });

  test('rejects wrong prefix, wrong field count, and bad ranges', () {
    expect(Td1Payload.tryParse('td2:abcd:30:1'), isNull);
    expect(Td1Payload.tryParse('td1:abcd:30'), isNull);
    expect(Td1Payload.tryParse('td1:abcd:0:1'), isNull);
    expect(Td1Payload.tryParse('td1:abcd:101:1'), isNull);
    expect(Td1Payload.tryParse('td1:abcd:30:5'), isNull);
    expect(Td1Payload.tryParse('td1:ab:30:1'), isNull);
    expect(Td1Payload.tryParse('td1:bad token:30:1'), isNull);
    expect(Td1Payload.tryParse('td1:abcd:x:1'), isNull);
  });
}
