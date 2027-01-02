import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/roster/om_roster.dart';

void main() {
  test('CSV, tab, dash and space formats parse to the same entries', () {
    const String csv = '101,Rahim\n102,Karim\n';
    const String tab = '101\tRahim\n102\tKarim\n';
    const String dash = '101 - Rahim\n102-Karim\n';
    const String space = '101 Rahim\n102 Karim\n';
    for (final String raw in <String>[csv, tab, dash, space]) {
      final RosterParseReport r = parseRosterText(raw);
      expect(
        r.entries.map((RosterEntry e) => e.roll).toList(),
        <String>['101', '102'],
      );
      expect(
        r.entries.map((RosterEntry e) => e.name).toList(),
        <String>['Rahim', 'Karim'],
      );
    }
  });

  test('header, blank lines and duplicates are reported, not imported', () {
    const String raw =
        'Roll,Name\n\n101,Rahim\n   \n101,Rahim again\n102,Karim\n';
    final RosterParseReport r = parseRosterText(raw);
    expect(r.skippedHeader, 1);
    expect(r.skippedBlank, 3);
    expect(r.duplicates, 1);
    expect(r.entries.length, 2);
    expect(r.entries.first.name, 'Rahim');
  });

  test('Bengali digits normalize to ASCII and leading zeros are stripped', () {
    const String raw = '০০১২,রহিম\n০০৭ করিম\n';
    final RosterParseReport r = parseRosterText(raw);
    expect(
      r.entries.map((RosterEntry e) => e.roll).toList(),
      <String>['12', '7'],
    );
    expect(r.entries.first.name, 'রহিম');
  });

  test('a roll already on the batch is a duplicate', () {
    final RosterParseReport r = parseRosterText(
      '101,Rahim\n103,Jamal\n',
      existingRolls: <String>{'101'},
    );
    expect(r.duplicates, 1);
    expect(r.entries.single.roll, '103');
  });

  test('a later line without a roll number is invalid', () {
    final RosterParseReport r =
        parseRosterText('Roll,Name\n101,Rahim\nnot a roll\n');
    expect(r.skippedHeader, 1);
    expect(r.invalid, 1);
    expect(r.entries.length, 1);
  });

  test('names collapse internal whitespace and trim', () {
    final RosterParseReport r = parseRosterText('  101 ,   Md.   Rahim  \n');
    expect(r.entries.single.name, 'Md. Rahim');
  });

  test('CRLF line endings are handled', () {
    final RosterParseReport r = parseRosterText('101,Rahim\r\n102,Karim\r\n');
    expect(r.entries.length, 2);
  });
}
