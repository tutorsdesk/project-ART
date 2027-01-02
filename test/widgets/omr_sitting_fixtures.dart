import 'dart:convert';

import 'package:pathdan/data/omr_batch_store.dart';
import 'package:pathdan/omr/omr_batch.dart';
import 'package:pathdan/roster/om_roster.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answer key for every fixture: fifteen As.
const String kFixtureKey = 'AAAAAAAAAAAAAAA';

/// A sheet with every answer 'A' except the questions in [wrong] (1-based).
ScannedSheet fixtureSheet(
  String id,
  String roll, {
  List<int> wrong = const <int>[],
  String answerOverride = '',
}) {
  final List<String> answers = List<String>.filled(15, 'A');
  for (final int q in wrong) {
    answers[q - 1] = 'B';
  }
  if (answerOverride.isNotEmpty) {
    for (int i = 0; i < answerOverride.length; i++) {
      answers[i] = answerOverride[i];
    }
  }
  return ScannedSheet(
    id: id,
    roll: roll,
    answers: answers.join(),
    setLetter: 'A',
  );
}

/// The fixture roster: four students, rolls 1–4.
const OmRoster kFixtureRoster = OmRoster(
  id: 'r1',
  name: 'Class 9',
  entries: <RosterEntry>[
    RosterEntry(roll: '1', name: 'Rahim'),
    RosterEntry(roll: '2', name: 'Karim'),
    RosterEntry(roll: '3', name: 'Sumi'),
    RosterEntry(roll: '4', name: 'Nila'),
  ],
);

/// Seeds SharedPreferences with an active sitting and, optionally, rosters.
void seedOmrPrefs({
  required List<ScannedSheet> sheets,
  bool linkRoster = true,
  List<OmRoster> rosters = const <OmRoster>[kFixtureRoster],
}) {
  final OmBatchSession session = OmBatchSession(
    id: 's1',
    title: 'Physics',
    questionCount: 15,
    answerKey: kFixtureKey,
    rosterId: linkRoster ? 'r1' : '',
    rosterName: linkRoster ? 'Class 9' : '',
    sheets: sheets,
  );
  SharedPreferences.setMockInitialValues(<String, Object>{
    kActiveSittingKey: jsonEncode(session.toMap()),
    kRostersKey: jsonEncode(<Object?>[
      for (final OmRoster r in rosters) r.toMap(),
    ]),
  });
}
