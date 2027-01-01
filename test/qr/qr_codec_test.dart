import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/qr/qr_codec.dart';
import 'package:pathdan/qr/qr_reed_solomon.dart';
import 'package:pathdan/qr/td1_payload.dart';

void main() {
  group('td1 QR round-trip', () {
    final List<Td1Payload> samples = <Td1Payload>[
      const Td1Payload(paperToken: 'Ab12_x-9', total: 30, set: 2),
      const Td1Payload(paperToken: 'SSC2027Bangla', total: 100, set: 4),
      const Td1Payload(paperToken: 'tok1', total: 25, set: 1),
    ];

    for (final Td1Payload payload in samples) {
      test('encode then decode returns ${payload.encode()}', () {
        final QrMatrix matrix = encodeTd1(payload);
        expect(decodeTd1(matrix), payload);
      });
    }

    test('survives a few damaged modules', () {
      final QrMatrix matrix = encodeTd1(samples.first);
      // Flip a handful of data modules well away from the finder patterns.
      final int n = matrix.size;
      for (final int i in <int>[n * 12 + 12, n * 14 + 9, n * 9 + 15]) {
        matrix.modules[i] ^= 1;
      }
      expect(decodeTd1(matrix), samples.first);
    });

    test('a non-td1 QR payload is rejected by the td1 decoder', () {
      final QrMatrix matrix = encodeQrBytes(
        Uint8List.fromList('hello world'.codeUnits),
      );
      expect(decodeTd1(matrix), isNull);
    });
  });

  group('Reed-Solomon', () {
    test('corrects up to half the check codewords in errors', () {
      final List<int> data = List<int>.generate(
        16,
        (int i) => (i * 37 + 5) & 0xFF,
      );
      final List<int> ecc = rsEncode(data, 10);
      final List<int> block = <int>[...data, ...ecc];
      block[0] ^= 0x5A;
      block[7] ^= 0xFF;
      block[20] ^= 0x01;
      expect(rsCorrect(block, 10), isTrue);
      expect(block.take(16).toList(), data);
    });
  });
}
