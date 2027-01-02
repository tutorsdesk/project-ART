import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/features/shell/workspace_shell.dart';

import '../support/fake_stores.dart';

Finder _navLabel(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

void main() {
  testWidgets('4-tab navigation switches tabs', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: WorkspaceShell(
          papers: FakePaperStore(),
          exams: FakeExamStore(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    int currentIndex() =>
        tester.widget<IndexedStack>(find.byType(IndexedStack)).index!;

    expect(currentIndex(), 0);
    expect(find.text('Recent'), findsOneWidget);

    await tester.tap(_navLabel('Papers'));
    await tester.pumpAndSettle();
    expect(currentIndex(), 1);

    await tester.tap(_navLabel('Results'));
    await tester.pumpAndSettle();
    expect(currentIndex(), 2);
    expect(find.text('Exam History'), findsOneWidget);

    await tester.tap(_navLabel('More'));
    await tester.pumpAndSettle();
    expect(currentIndex(), 3);
    expect(find.text('Account & App'), findsOneWidget);

    await tester.tap(_navLabel('Home'));
    await tester.pumpAndSettle();
    expect(currentIndex(), 0);
  });
}
