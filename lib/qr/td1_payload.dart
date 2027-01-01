/// Payload for the optional OMR QR code: `td1:<paperToken>:<total>:<set>`.
///
/// This is the pure-Dart payload codec only. The QR matrix encoder and decoder
/// are not implemented yet. Nothing here touches platform plugins, so it is
/// safe on Windows and in headless tests.
final class Td1Payload {
  const Td1Payload({
    required this.paperToken,
    required this.total,
    required this.set,
  });

  static final RegExp _token = RegExp(r'^[A-Za-z0-9_-]{4,64}$');
  static const String prefix = 'td1';

  final String paperToken;
  final int total;
  final int set;

  String encode() => '$prefix:$paperToken:$total:$set';

  /// Parses a payload, returning null for anything malformed or out of range.
  static Td1Payload? tryParse(String raw) {
    final List<String> parts = raw.trim().split(':');
    if (parts.length != 4 || parts[0] != prefix) {
      return null;
    }
    final String token = parts[1];
    if (!_token.hasMatch(token)) {
      return null;
    }
    final int? total = int.tryParse(parts[2]);
    final int? set = int.tryParse(parts[3]);
    if (total == null || set == null) {
      return null;
    }
    if (total < 1 || total > 100 || set < 1 || set > 4) {
      return null;
    }
    return Td1Payload(paperToken: token, total: total, set: set);
  }

  @override
  bool operator ==(Object other) =>
      other is Td1Payload &&
      other.paperToken == paperToken &&
      other.total == total &&
      other.set == set;

  @override
  int get hashCode => Object.hash(paperToken, total, set);
}
