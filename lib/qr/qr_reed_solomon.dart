/// Reed-Solomon over GF(256) with the QR primitive polynomial 0x11D.
/// Generator roots are alpha^0 .. alpha^(ecCount-1), as QR requires.
library;

final class _GaloisTables {
  _GaloisTables() {
    int x = 1;
    for (int i = 0; i < 255; i++) {
      exp[i] = x;
      log[x] = i;
      x <<= 1;
      if ((x & 0x100) != 0) {
        x ^= 0x11D;
      }
    }
    for (int i = 255; i < 512; i++) {
      exp[i] = exp[i - 255];
    }
  }

  final List<int> exp = List<int>.filled(512, 0);
  final List<int> log = List<int>.filled(256, 0);
}

final _GaloisTables _gf = _GaloisTables();

int _gfMul(int a, int b) {
  if (a == 0 || b == 0) {
    return 0;
  }
  return _gf.exp[_gf.log[a] + _gf.log[b]];
}

int _gfDiv(int a, int b) {
  if (a == 0) {
    return 0;
  }
  return _gf.exp[(_gf.log[a] + 255 - _gf.log[b]) % 255];
}

int _gfInv(int a) => _gf.exp[255 - _gf.log[a]];

int _gfPow(int x, int p) {
  if (p == 0) {
    return 1;
  }
  if (x == 0) {
    return 0;
  }
  return _gf.exp[(_gf.log[x] * p) % 255];
}

/// Generator polynomial (highest power first) with roots alpha^0..alpha^(n-1).
List<int> _generator(int ecCount) {
  List<int> g = <int>[1];
  for (int i = 0; i < ecCount; i++) {
    final List<int> next = List<int>.filled(g.length + 1, 0);
    for (int j = 0; j < g.length; j++) {
      next[j] ^= g[j];
      next[j + 1] ^= _gfMul(g[j], _gf.exp[i]);
    }
    g = next;
  }
  return g;
}

/// Returns the [ecCount] check codewords for [data].
List<int> rsEncode(List<int> data, int ecCount) {
  final List<int> gen = _generator(ecCount);
  final List<int> rem = List<int>.filled(ecCount, 0);
  for (final int d in data) {
    final int factor = d ^ rem[0];
    for (int i = 0; i < ecCount - 1; i++) {
      rem[i] = rem[i + 1];
    }
    rem[ecCount - 1] = 0;
    for (int i = 0; i < ecCount; i++) {
      rem[i] ^= _gfMul(gen[i + 1], factor);
    }
  }
  return rem;
}

/// Corrects [codeword] (data then check codewords) in place. Returns false when
/// the block is uncorrectable, in which case [codeword] must be discarded.
bool rsCorrect(List<int> codeword, int ecCount) {
  final int n = codeword.length;
  final List<int> synd = _syndromes(codeword, ecCount);
  if (synd.every((int s) => s == 0)) {
    return true;
  }

  // Berlekamp-Massey: lambda is the error locator, little-endian.
  List<int> lambda = <int>[1];
  List<int> prev = <int>[1];
  int errorCount = 0;
  int m = 1;
  int prevDiscrepancy = 1;
  for (int r = 0; r < ecCount; r++) {
    int d = synd[r];
    for (int i = 1; i <= errorCount && i < lambda.length; i++) {
      d ^= _gfMul(lambda[i], synd[r - i]);
    }
    if (d == 0) {
      m++;
      continue;
    }
    final List<int> before = List<int>.of(lambda);
    final int coef = _gfMul(d, _gfInv(prevDiscrepancy));
    final int needed = prev.length + m;
    while (lambda.length < needed) {
      lambda.add(0);
    }
    for (int i = 0; i < prev.length; i++) {
      lambda[i + m] ^= _gfMul(coef, prev[i]);
    }
    if (2 * errorCount <= r) {
      errorCount = r + 1 - errorCount;
      prev = before;
      prevDiscrepancy = d;
      m = 1;
    } else {
      m++;
    }
  }
  while (lambda.length > 1 && lambda.last == 0) {
    lambda.removeLast();
  }
  final int degree = lambda.length - 1;
  if (degree == 0 || degree > ecCount ~/ 2) {
    return false;
  }

  // Chien search: an error at index k has locator X = alpha^(n-1-k).
  final List<int> errorIndices = <int>[];
  for (int k = 0; k < n; k++) {
    final int p = n - 1 - k;
    final int xInv = _gf.exp[(255 - p % 255) % 255];
    int val = 0;
    for (int i = lambda.length - 1; i >= 0; i--) {
      val = _gfMul(val, xInv) ^ lambda[i];
    }
    if (val == 0) {
      errorIndices.add(k);
    }
  }
  if (errorIndices.length != degree) {
    return false;
  }

  // Error evaluator omega = (S * lambda) mod x^ecCount, then Forney.
  final List<int> omega = List<int>.filled(ecCount, 0);
  for (int i = 0; i < ecCount; i++) {
    for (int j = 0; j <= i && j < lambda.length; j++) {
      omega[i] ^= _gfMul(lambda[j], synd[i - j]);
    }
  }
  for (final int k in errorIndices) {
    final int p = n - 1 - k;
    final int xInv = _gf.exp[(255 - p % 255) % 255];
    int num = 0;
    for (int i = ecCount - 1; i >= 0; i--) {
      num = _gfMul(num, xInv) ^ omega[i];
    }
    int den = 0;
    for (int i = 1; i < lambda.length; i += 2) {
      den ^= _gfMul(lambda[i], _gfPow(xInv, i - 1));
    }
    if (den == 0) {
      return false;
    }
    codeword[k] ^= _gfMul(_gf.exp[p % 255], _gfDiv(num, den));
  }

  return _syndromes(codeword, ecCount).every((int s) => s == 0);
}

List<int> _syndromes(List<int> codeword, int ecCount) {
  final List<int> synd = List<int>.filled(ecCount, 0);
  for (int j = 0; j < ecCount; j++) {
    int s = 0;
    for (final int c in codeword) {
      s = _gfMul(s, _gf.exp[j]) ^ c;
    }
    synd[j] = s;
  }
  return synd;
}
