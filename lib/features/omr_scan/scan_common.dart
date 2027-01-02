import '../../omr/omr_batch.dart';
import '../../roster/om_roster.dart';

/// Loads rosters, and treats a corrupt roster payload as "no rosters" so the
/// scan flow never dies on one bad row.
Future<List<OmRoster>> loadRostersSafe(RosterStore store) async {
  try {
    return await store.loadRosters();
  } on Object {
    return <OmRoster>[];
  }
}

/// Roster with [id], or null when none is linked or it was deleted.
OmRoster? rosterById(List<OmRoster> rosters, String id) {
  if (id.isEmpty) {
    return null;
  }
  for (final OmRoster r in rosters) {
    if (r.id == id) {
      return r;
    }
  }
  return null;
}

/// Ten roll boxes: digits, '?' unclear, and '-' for any missing digit.
List<String> rollCells(String roll) {
  final List<String> cells = roll.split('').toList();
  while (cells.length < 10) {
    cells.add('-');
  }
  return cells.take(10).toList();
}

/// "Physics · 30Q" style subtitle.
String sittingSubtitle(OmBatchSession s) {
  return '${s.title} · ${s.questionCount}Q';
}

/// Score text for a row: "72%" or "-" when there is no score.
String percentText(int? value) => value == null ? '-' : '$value%';
