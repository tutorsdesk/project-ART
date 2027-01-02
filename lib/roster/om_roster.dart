import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/bengali_digits.dart';

/// One student on a batch roster. [roll] is normalized: ASCII digits and no
/// leading zeros, so it matches the roll read from a scanned sheet.
final class RosterEntry {
  const RosterEntry({required this.roll, required this.name});

  final String roll;
  final String name;

  Map<String, Object?> toMap() {
    return <String, Object?>{'roll': roll, 'name': name};
  }

  static RosterEntry? tryFromMap(Object? raw) {
    if (raw is! Map<String, Object?>) {
      return null;
    }
    final Object? roll = raw['roll'];
    final Object? name = raw['name'];
    if (roll is! String || roll.isEmpty || name is! String) {
      return null;
    }
    return RosterEntry(roll: roll, name: name);
  }
}

/// A named batch of students, stored as one roster.
final class OmRoster {
  const OmRoster({
    required this.id,
    required this.name,
    this.entries = const <RosterEntry>[],
  });

  final String id;
  final String name;
  final List<RosterEntry> entries;

  OmRoster copyWith({String? name, List<RosterEntry>? entries}) {
    return OmRoster(
      id: id,
      name: name ?? this.name,
      entries: entries ?? this.entries,
    );
  }

  /// Returns true when [roll] is already on this roster.
  bool hasRoll(String roll) {
    for (final RosterEntry e in entries) {
      if (e.roll == roll) {
        return true;
      }
    }
    return false;
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'entries': <Map<String, Object?>>[
        for (final RosterEntry e in entries) e.toMap(),
      ],
    };
  }

  static OmRoster? tryFromMap(Object? raw) {
    if (raw is! Map<String, Object?>) {
      return null;
    }
    final Object? id = raw['id'];
    final Object? name = raw['name'];
    final Object? rows = raw['entries'];
    if (id is! String || name is! String || rows is! List<Object?>) {
      return null;
    }
    final List<RosterEntry> entries = <RosterEntry>[];
    for (final Object? row in rows) {
      final RosterEntry? entry = RosterEntry.tryFromMap(row);
      if (entry != null) {
        entries.add(entry);
      }
    }
    return OmRoster(id: id, name: name, entries: entries);
  }
}

/// Result of parsing pasted roster text, with counts for the report toast.
final class RosterParseReport {
  const RosterParseReport({
    required this.entries,
    required this.skippedBlank,
    required this.skippedHeader,
    required this.duplicates,
    required this.invalid,
  });

  final List<RosterEntry> entries;
  final int skippedBlank;
  final int skippedHeader;
  final int duplicates;
  final int invalid;
}

/// Matches a line that starts with a roll number. The roll may use Bengali
/// digits. After it comes an optional separator (comma, tab, pipe, colon or
/// dash), then the name. A plain space also separates roll and name.
final RegExp _rollLine = RegExp(r'^\s*([0-9০-৯]+)\s*(?:[,\t|:\-]\s*)?(.*)$');

/// Parses pasted roster text. Accepts CSV, tab, dash, and space formats.
///
/// Rules:
/// - blank lines are skipped;
/// - a first non-blank line with no leading roll number is treated as a
///   header and skipped;
/// - other lines without a roll number are counted as invalid;
/// - a repeated roll keeps its first occurrence and counts as a duplicate;
/// - rolls are normalized (Bengali digits to ASCII, leading zeros removed).
RosterParseReport parseRosterText(
  String raw, {
  Set<String> existingRolls = const <String>{},
}) {
  final List<RosterEntry> entries = <RosterEntry>[];
  final Set<String> seen = <String>{...existingRolls};
  int blank = 0;
  int header = 0;
  int duplicates = 0;
  int invalid = 0;
  bool sawContent = false;

  for (final String line in raw.split(RegExp(r'\r?\n'))) {
    if (line.trim().isEmpty) {
      blank += 1;
      continue;
    }
    final RegExpMatch? match = _rollLine.firstMatch(line);
    if (match == null) {
      if (!sawContent) {
        header += 1;
      } else {
        invalid += 1;
      }
      sawContent = true;
      continue;
    }
    sawContent = true;
    final String roll = normalizeRoll(match.group(1) ?? '');
    if (roll.isEmpty) {
      invalid += 1;
      continue;
    }
    if (seen.contains(roll)) {
      duplicates += 1;
      continue;
    }
    seen.add(roll);
    final String name =
        (match.group(2) ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    entries.add(RosterEntry(roll: roll, name: name));
  }

  return RosterParseReport(
    entries: entries,
    skippedBlank: blank,
    skippedHeader: header,
    duplicates: duplicates,
    invalid: invalid,
  );
}

abstract interface class RosterStore {
  Future<List<OmRoster>> loadRosters();

  /// Inserts or replaces [roster] by id.
  Future<void> saveRoster(OmRoster roster);

  Future<void> deleteRoster(String id);
}

const String kRostersKey = 'rosters_v1';

/// Stores every batch roster as one JSON list in SharedPreferences.
final class PrefsRosterStore implements RosterStore {
  const PrefsRosterStore();

  @override
  Future<List<OmRoster>> loadRosters() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final Object? raw = prefs.get(kRostersKey);
    if (raw is! String || raw.isEmpty) {
      return <OmRoster>[];
    }
    final Object? decoded = jsonDecode(raw);
    if (decoded is! List<Object?>) {
      throw const FormatException('rosters payload is not a list');
    }
    final List<OmRoster> rosters = <OmRoster>[];
    for (final Object? row in decoded) {
      final OmRoster? roster = OmRoster.tryFromMap(row);
      if (roster != null) {
        rosters.add(roster);
      }
    }
    return rosters;
  }

  @override
  Future<void> saveRoster(OmRoster roster) async {
    final List<OmRoster> all = await loadRosters();
    final int index = all.indexWhere((OmRoster r) => r.id == roster.id);
    if (index >= 0) {
      all[index] = roster;
    } else {
      all.add(roster);
    }
    await _write(all);
  }

  @override
  Future<void> deleteRoster(String id) async {
    final List<OmRoster> all = await loadRosters();
    all.removeWhere((OmRoster r) => r.id == id);
    await _write(all);
  }

  Future<void> _write(List<OmRoster> rosters) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      kRostersKey,
      jsonEncode(<Map<String, Object?>>[
        for (final OmRoster r in rosters) r.toMap(),
      ]),
    );
  }
}
