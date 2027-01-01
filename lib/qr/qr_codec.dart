import 'dart:convert';
import 'dart:typed_data';

import 'qr_reed_solomon.dart';
import 'td1_payload.dart';

/// A QR symbol: [size] x [size] modules, row-major, 1 = dark.
final class QrMatrix {
  QrMatrix({required this.version, required this.size, required this.modules});

  final int version;
  final int size;
  final Uint8List modules;

  bool isDark(int x, int y) => modules[y * size + x] == 1;
}

/// Version parameters for byte mode at error-correction level M.
final class _Spec {
  const _Spec({
    required this.version,
    required this.blockData,
    required this.eccPerBlock,
    required this.alignment,
  });

  final int version;
  final List<int> blockData;
  final int eccPerBlock;
  final List<int> alignment;

  int get size => 17 + 4 * version;

  int get dataCodewords {
    int sum = 0;
    for (final int d in blockData) {
      sum += d;
    }
    return sum;
  }

  int get totalCodewords => dataCodewords + eccPerBlock * blockData.length;
}

const List<_Spec> _specsM = <_Spec>[
  _Spec(version: 1, blockData: <int>[16], eccPerBlock: 10, alignment: <int>[]),
  _Spec(
    version: 2,
    blockData: <int>[28],
    eccPerBlock: 16,
    alignment: <int>[6, 18],
  ),
  _Spec(
    version: 3,
    blockData: <int>[44],
    eccPerBlock: 26,
    alignment: <int>[6, 22],
  ),
  _Spec(
    version: 4,
    blockData: <int>[32, 32],
    eccPerBlock: 18,
    alignment: <int>[6, 26],
  ),
];

_Spec? _specFor(int version) {
  for (final _Spec spec in _specsM) {
    if (spec.version == version) {
      return spec;
    }
  }
  return null;
}

_Spec _chooseSpec(int byteCount) {
  for (final _Spec spec in _specsM) {
    // 4-bit mode + 8-bit count + 8 bits per byte.
    if (12 + 8 * byteCount <= spec.dataCodewords * 8) {
      return spec;
    }
  }
  throw ArgumentError.value(
    byteCount,
    'byteCount',
    'too long for versions 1-4 at ECC M',
  );
}

bool _maskBit(int mask, int x, int y) {
  switch (mask) {
    case 0:
      return (x + y) % 2 == 0;
    case 1:
      return y % 2 == 0;
    case 2:
      return x % 3 == 0;
    case 3:
      return (x + y) % 3 == 0;
    case 4:
      return (x ~/ 3 + y ~/ 2) % 2 == 0;
    case 5:
      return (x * y) % 2 + (x * y) % 3 == 0;
    case 6:
      return ((x * y) % 2 + (x * y) % 3) % 2 == 0;
    default:
      return ((x + y) % 2 + (x * y) % 3) % 2 == 0;
  }
}

/// Format information for ECC M (bits 00) and [mask], BCH-protected and masked.
int _formatBits(int mask) {
  final int data = mask; // ECC M = 00
  int rem = data;
  for (int i = 0; i < 10; i++) {
    rem = (rem << 1) ^ ((rem >> 9) * 0x537);
  }
  return ((data << 10) | rem) ^ 0x5412;
}

/// Position (x, y) of format bit [i] in the first copy.
(int, int) _formatPosCopy1(int i, int n) {
  if (i <= 5) {
    return (8, i);
  }
  if (i == 6) {
    return (8, 7);
  }
  if (i == 7) {
    return (8, 8);
  }
  if (i == 8) {
    return (7, 8);
  }
  return (14 - i, 8);
}

int _popcount(int v) {
  int c = 0;
  int x = v;
  while (x != 0) {
    c += x & 1;
    x >>= 1;
  }
  return c;
}

int _linePenalty(List<int> line) {
  int penalty = 0;
  int run = 1;
  for (int i = 1; i <= line.length; i++) {
    if (i < line.length && line[i] == line[i - 1]) {
      run++;
    } else {
      if (run >= 5) {
        penalty += 3 + (run - 5);
      }
      run = 1;
    }
  }
  const List<int> p1 = <int>[1, 0, 1, 1, 1, 0, 1, 0, 0, 0, 0];
  const List<int> p2 = <int>[0, 0, 0, 0, 1, 0, 1, 1, 1, 0, 1];
  for (int i = 0; i + 11 <= line.length; i++) {
    bool a = true;
    bool b = true;
    for (int k = 0; k < 11; k++) {
      if (line[i + k] != p1[k]) {
        a = false;
      }
      if (line[i + k] != p2[k]) {
        b = false;
      }
    }
    if (a || b) {
      penalty += 40;
    }
  }
  return penalty;
}

/// Working symbol: module values plus a flag for reserved (function) modules.
final class _Canvas {
  _Canvas(this.spec)
    : size = spec.size,
      modules = Uint8List(spec.size * spec.size),
      reserved = Uint8List(spec.size * spec.size);

  _Canvas._copy(_Canvas other)
    : spec = other.spec,
      size = other.size,
      modules = Uint8List.fromList(other.modules),
      reserved = Uint8List.fromList(other.reserved);

  final _Spec spec;
  final int size;
  final Uint8List modules;
  final Uint8List reserved;

  _Canvas copy() => _Canvas._copy(this);

  void _set(int x, int y, bool dark) {
    final int i = y * size + x;
    modules[i] = dark ? 1 : 0;
    reserved[i] = 1;
  }

  void _finder(int x0, int y0) {
    for (int dy = -1; dy <= 7; dy++) {
      for (int dx = -1; dx <= 7; dx++) {
        final int x = x0 + dx;
        final int y = y0 + dy;
        if (x < 0 || y < 0 || x >= size || y >= size) {
          continue;
        }
        final bool inside = dx >= 0 && dx <= 6 && dy >= 0 && dy <= 6;
        final bool dark = inside &&
            (dx == 0 || dx == 6 || dy == 0 || dy == 6 ||
                (dx >= 2 && dx <= 4 && dy >= 2 && dy <= 4));
        _set(x, y, dark);
      }
    }
  }

  void _alignment(int cx, int cy) {
    for (int dy = -2; dy <= 2; dy++) {
      for (int dx = -2; dx <= 2; dx++) {
        final int m = dx.abs() > dy.abs() ? dx.abs() : dy.abs();
        _set(cx + dx, cy + dy, m != 1);
      }
    }
  }

  void drawFunctionPatterns() {
    final int n = size;
    _finder(0, 0);
    _finder(n - 7, 0);
    _finder(0, n - 7);
    for (int i = 8; i < n - 8; i++) {
      _set(6, i, i % 2 == 0);
      _set(i, 6, i % 2 == 0);
    }
    final List<int> align = spec.alignment;
    for (final int ay in align) {
      for (final int ax in align) {
        final bool nearFinder = (ax == align.first && ay == align.first) ||
            (ax == align.first && ay == align.last) ||
            (ax == align.last && ay == align.first);
        if (!nearFinder) {
          _alignment(ax, ay);
        }
      }
    }
    drawFormat(0);
    _set(8, n - 8, true);
  }

  void drawFormat(int mask) {
    final int bits = _formatBits(mask);
    bool bit(int i) => ((bits >> i) & 1) == 1;
    for (int i = 0; i < 15; i++) {
      final (int, int) copy1 = _formatPosCopy1(i, size);
      _set(copy1.$1, copy1.$2, bit(i));
    }
    for (int i = 0; i < 8; i++) {
      _set(size - 1 - i, 8, bit(i));
    }
    for (int i = 8; i < 15; i++) {
      _set(8, size - 15 + i, bit(i));
    }
  }

  /// Module indexes of non-reserved modules in QR zigzag placement order.
  List<int> dataOrder() {
    final List<int> order = <int>[];
    for (int right = size - 1; right >= 1; right -= 2) {
      if (right == 6) {
        right = 5;
      }
      for (int vert = 0; vert < size; vert++) {
        for (int j = 0; j < 2; j++) {
          final int x = right - j;
          final bool upward = ((right + 1) & 2) == 0;
          final int y = upward ? size - 1 - vert : vert;
          if (reserved[y * size + x] == 0) {
            order.add(y * size + x);
          }
        }
      }
    }
    return order;
  }

  void applyMask(int mask) {
    for (int y = 0; y < size; y++) {
      for (int x = 0; x < size; x++) {
        final int i = y * size + x;
        if (reserved[i] == 0 && _maskBit(mask, x, y)) {
          modules[i] ^= 1;
        }
      }
    }
  }

  int penalty() {
    final int n = size;
    int p = 0;
    for (int a = 0; a < n; a++) {
      final List<int> row = List<int>.generate(
        n,
        (int b) => modules[a * n + b],
      );
      final List<int> col = List<int>.generate(
        n,
        (int b) => modules[b * n + a],
      );
      p += _linePenalty(row) + _linePenalty(col);
    }
    for (int y = 0; y < n - 1; y++) {
      for (int x = 0; x < n - 1; x++) {
        final int v = modules[y * n + x];
        if (v == modules[y * n + x + 1] &&
            v == modules[(y + 1) * n + x] &&
            v == modules[(y + 1) * n + x + 1]) {
          p += 3;
        }
      }
    }
    int dark = 0;
    for (final int v in modules) {
      dark += v;
    }
    final double percent = dark * 100.0 / (n * n);
    final int k = ((percent - 50).abs() / 5).floor();
    return p + 10 * k;
  }
}

List<int> _dataBits(Uint8List data, _Spec spec) {
  final List<int> bits = <int>[];
  void put(int value, int length) {
    for (int i = length - 1; i >= 0; i--) {
      bits.add((value >> i) & 1);
    }
  }

  final int capacity = spec.dataCodewords * 8;
  put(0x4, 4); // byte mode
  put(data.length, 8);
  for (final int b in data) {
    put(b, 8);
  }
  final int remaining = capacity - bits.length;
  final int terminator = remaining < 4 ? remaining : 4;
  for (int i = 0; i < terminator; i++) {
    bits.add(0);
  }
  while (bits.length % 8 != 0) {
    bits.add(0);
  }
  int pad = 0xEC;
  while (bits.length < capacity) {
    put(pad, 8);
    pad = pad == 0xEC ? 0x11 : 0xEC;
  }
  return bits;
}

Uint8List _interleaveWithEcc(Uint8List data, _Spec spec) {
  final List<Uint8List> blocks = <Uint8List>[];
  final List<List<int>> eccs = <List<int>>[];
  int offset = 0;
  for (final int len in spec.blockData) {
    final Uint8List block = data.sublist(offset, offset + len);
    blocks.add(block);
    eccs.add(rsEncode(block, spec.eccPerBlock));
    offset += len;
  }
  final List<int> out = <int>[];
  int maxData = 0;
  for (final int len in spec.blockData) {
    if (len > maxData) {
      maxData = len;
    }
  }
  for (int i = 0; i < maxData; i++) {
    for (final Uint8List block in blocks) {
      if (i < block.length) {
        out.add(block[i]);
      }
    }
  }
  for (int e = 0; e < spec.eccPerBlock; e++) {
    for (final List<int> ecc in eccs) {
      out.add(ecc[e]);
    }
  }
  return Uint8List.fromList(out);
}

/// Encodes raw bytes as a QR symbol (byte mode, ECC M, versions 1-4).
QrMatrix encodeQrBytes(Uint8List data) {
  final _Spec spec = _chooseSpec(data.length);
  final List<int> bits = _dataBits(data, spec);
  final Uint8List dataBytes = Uint8List(spec.dataCodewords);
  for (int i = 0; i < bits.length; i++) {
    if (bits[i] == 1) {
      dataBytes[i >> 3] |= 1 << (7 - (i & 7));
    }
  }
  final Uint8List codewords = _interleaveWithEcc(dataBytes, spec);

  final _Canvas base = _Canvas(spec)..drawFunctionPatterns();
  final List<int> order = base.dataOrder();
  for (int i = 0; i < codewords.length * 8; i++) {
    final int bit = (codewords[i >> 3] >> (7 - (i & 7))) & 1;
    base.modules[order[i]] = bit;
  }

  int bestMask = 0;
  int bestPenalty = 0x7fffffff;
  for (int mask = 0; mask < 8; mask++) {
    final _Canvas trial = base.copy()
      ..applyMask(mask)
      ..drawFormat(mask);
    final int p = trial.penalty();
    if (p < bestPenalty) {
      bestPenalty = p;
      bestMask = mask;
    }
  }
  base.applyMask(bestMask);
  base.drawFormat(bestMask);
  return QrMatrix(
    version: spec.version,
    size: spec.size,
    modules: base.modules,
  );
}

/// Decodes a QR symbol produced by [encodeQrBytes] (versions 1-4, ECC M).
/// Tolerates up to 3 format-bit errors and up to the RS correction limit of
/// damaged codewords. Returns null when the symbol cannot be trusted.
Uint8List? decodeQrMatrix(QrMatrix matrix) {
  final int n = matrix.size;
  if (n < 21 || (n - 17) % 4 != 0) {
    return null;
  }
  final _Spec? spec = _specFor((n - 17) ~/ 4);
  if (spec == null) {
    return null;
  }
  final Uint8List m = matrix.modules;

  int raw = 0;
  for (int i = 0; i < 15; i++) {
    final (int, int) pos = _formatPosCopy1(i, n);
    raw |= m[pos.$2 * n + pos.$1] << i;
  }
  int bestMask = -1;
  int bestDistance = 99;
  for (int mask = 0; mask < 8; mask++) {
    final int d = _popcount(_formatBits(mask) ^ raw);
    if (d < bestDistance) {
      bestDistance = d;
      bestMask = mask;
    }
  }
  if (bestDistance > 3) {
    return null;
  }

  final _Canvas canvas = _Canvas(spec)..drawFunctionPatterns();
  final List<int> order = canvas.dataOrder();
  final int total = spec.totalCodewords;
  final Uint8List cw = Uint8List(total);
  for (int i = 0; i < total * 8 && i < order.length; i++) {
    final int idx = order[i];
    final int x = idx % n;
    final int y = idx ~/ n;
    final int bit = m[idx] ^ (_maskBit(bestMask, x, y) ? 1 : 0);
    if (bit == 1) {
      cw[i >> 3] |= 1 << (7 - (i & 7));
    }
  }

  final List<int> blocks = spec.blockData;
  final int ecc = spec.eccPerBlock;
  final List<List<int>> dataBlocks = <List<int>>[
    for (final int len in blocks) List<int>.filled(len, 0),
  ];
  final List<List<int>> eccBlocks = <List<int>>[
    for (int b = 0; b < blocks.length; b++) List<int>.filled(ecc, 0),
  ];
  int maxData = 0;
  for (final int len in blocks) {
    if (len > maxData) {
      maxData = len;
    }
  }
  int pos = 0;
  for (int i = 0; i < maxData; i++) {
    for (int b = 0; b < blocks.length; b++) {
      if (i < blocks[b]) {
        dataBlocks[b][i] = cw[pos++];
      }
    }
  }
  for (int e = 0; e < ecc; e++) {
    for (int b = 0; b < blocks.length; b++) {
      eccBlocks[b][e] = cw[pos++];
    }
  }

  final List<int> payloadBytes = <int>[];
  for (int b = 0; b < blocks.length; b++) {
    final List<int> block = <int>[...dataBlocks[b], ...eccBlocks[b]];
    if (!rsCorrect(block, ecc)) {
      return null;
    }
    payloadBytes.addAll(block.take(blocks[b]));
  }
  return _parseByteMode(payloadBytes);
}

Uint8List? _parseByteMode(List<int> bytes) {
  if (bytes.length < 2) {
    return null;
  }
  int bitPos = 0;
  int readBits(int count) {
    int value = 0;
    for (int i = 0; i < count; i++) {
      final int byte = bytes[bitPos >> 3];
      value = (value << 1) | ((byte >> (7 - (bitPos & 7))) & 1);
      bitPos++;
    }
    return value;
  }

  if (readBits(4) != 4) {
    return null;
  }
  final int count = readBits(8);
  if (count * 8 > bytes.length * 8 - 12) {
    return null;
  }
  final Uint8List out = Uint8List(count);
  for (int i = 0; i < count; i++) {
    out[i] = readBits(8);
  }
  return out;
}

/// Encodes a td1 payload as a QR symbol.
QrMatrix encodeTd1(Td1Payload payload) {
  return encodeQrBytes(Uint8List.fromList(utf8.encode(payload.encode())));
}

/// Decodes a td1 payload from a QR symbol, or null if it is not one.
Td1Payload? decodeTd1(QrMatrix matrix) {
  final Uint8List? bytes = decodeQrMatrix(matrix);
  if (bytes == null) {
    return null;
  }
  return Td1Payload.tryParse(utf8.decode(bytes, allowMalformed: true));
}
