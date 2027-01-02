import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/core/localization.dart';
import 'package:pathdan/features/more/settings_screen.dart';
import 'package:pathdan/features/shell/workspace_shell.dart';
import 'package:pathdan/paper/paper_document.dart';
import 'package:pathdan/paper/paper_labels.dart';
import 'package:pathdan/paper/paper_pdf.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_stores.dart';

const PaperDocument _doc = PaperDocument(
  id: 'loc',
  title: 'Physics Term Test',
  subject: 'Physics',
  year: '2027',
  timeLimitMinutes: 90,
  questions: <PaperQuestion>[
    PaperQuestion(
      id: 'q1',
      kind: QuestionKind.mcq,
      text: 'Unit of force?',
      marks: 1,
      options: <String>['Newton', 'Joule'],
    ),
  ],
);

Finder _navLabel(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    appLanguage.value = kLangEnglish;
  });

  tearDown(() {
    appLanguage.value = kLangEnglish;
  });

  group('translation table', () {
    test('English passes through unchanged', () {
      expect(translateFor('Settings', kLangEnglish), 'Settings');
    });

    test('Bangla maps known keys and keeps unknown keys', () {
      expect(translateFor('Settings', kLangBangla), 'সেটিংস');
      expect(translateFor('Not a key', kLangBangla), 'Not a key');
    });

    test('paper preview strings have Bangla text', () {
      expect(translateFor('Untitled paper', kLangBangla), 'অনামী প্রশ্নপত্র');
      expect(
        translateFor('Multiple Choice', kLangBangla),
        isNot('Multiple Choice'),
      );
      expect(translateFor('(empty question)', kLangBangla), '(খালি প্রশ্ন)');
    });

    test('every core tab has a Bangla label', () {
      for (final String tab in <String>['Home', 'Papers', 'Results', 'More']) {
        expect(translateFor(tab, kLangBangla), isNot(tab));
      }
    });

    test('Bengali digits replace western digits', () {
      expect(bengaliDigits(2027), '২০২৭');
    });
  });

  group('PDF labels', () {
    test('time limit uses Bangla words and Bengali digits', () {
      expect(localizedTimeLimit(90, kLangBangla), '১ ঘণ্টা ৩০ মিনিট');
      expect(localizedTimeLimit(90, kLangEnglish), '1 hour 30 minutes');
      expect(localizedTimeLimit(0, kLangBangla), 'সময়সীমা নেই');
    });

    test('section titles switch with the language', () {
      final String english = sectionTitleOf(QuestionKind.mcq);
      expect(translateFor(english, kLangEnglish), 'Multiple Choice');
      expect(translateFor(english, kLangBangla), 'বহুনির্বাচনী');
    });

    test('English and Bangla PDFs are built with different labels', () async {
      final english = await buildPaperPdf(_doc);
      final bangla = await buildPaperPdf(_doc, language: kLangBangla);
      expect(String.fromCharCodes(bangla.take(4)), '%PDF');
      expect(bangla, isNot(equals(english)));
    });
  });

  testWidgets('Settings toggle switches live strings and saves the choice', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      TdLanguageScope(child: const MaterialApp(home: SettingsScreen())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();
    expect(appLanguage.value, kLangBangla);
    expect(find.text('সেটিংস'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(kLanguageKey), kLangBangla);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(prefs.getString(kLanguageKey), kLangEnglish);
  });

  testWidgets('bottom tabs follow the language', (WidgetTester tester) async {
    await tester.pumpWidget(
      TdLanguageScope(
        child: MaterialApp(
          home: WorkspaceShell(
            papers: FakePaperStore(),
            exams: FakeExamStore(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_navLabel('Papers'), findsOneWidget);

    appLanguage.value = kLangBangla;
    await tester.pumpAndSettle();
    expect(_navLabel('প্রশ্নপত্র'), findsOneWidget);
    expect(_navLabel('Papers'), findsNothing);
    expect(_navLabel('আরও'), findsOneWidget);
  });
}
