import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/roster/om_roster.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('save, reload and delete a batch roster', () async {
    const PrefsRosterStore store = PrefsRosterStore();
    await store.saveRoster(
      const OmRoster(
        id: 'a',
        name: 'Section A',
        entries: <RosterEntry>[RosterEntry(roll: '7', name: 'Rahim')],
      ),
    );
    final List<OmRoster> loaded = await store.loadRosters();
    expect(loaded.single.name, 'Section A');
    expect(loaded.single.entries.single.roll, '7');

    await store.saveRoster(
      loaded.single.copyWith(name: 'Section A (renamed)'),
    );
    expect((await store.loadRosters()).single.name, 'Section A (renamed)');

    await store.deleteRoster('a');
    expect(await store.loadRosters(), isEmpty);
  });

  test('a corrupt payload throws so the screen can show its error state',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      kRostersKey: '{not a list',
    });
    await expectLater(
      const PrefsRosterStore().loadRosters(),
      throwsA(isA<FormatException>()),
    );
  });
}
