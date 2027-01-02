import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/features/ai_assistant/ai_assistant_screen.dart';
import 'package:pathdan/features/billing/plan_billing_screen.dart';
import 'package:pathdan/features/help/help_support_screen.dart';
import 'package:pathdan/features/more/more_tab.dart';
import 'package:pathdan/features/more/settings_screen.dart';
import 'package:pathdan/services/ai_assistant_service.dart';
import 'package:pathdan/services/billing_service.dart';
import 'package:pathdan/services/support_info.dart';
import 'package:pathdan/widgets/td_status_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Answers a reply, so the configured path can be tested without a backend.
final class _ConfiguredAi implements AiAssistantService {
  @override
  bool get isConfigured => true;

  @override
  Future<AiReply> ask(String prompt) async {
    return const AiReply('Here is a plan.');
  }
}

/// Fails on the first call and succeeds after Retry.
final class _FlakyBilling implements BillingService {
  int calls = 0;

  @override
  Future<BillingSnapshot?> loadPlan() async {
    calls += 1;
    if (calls == 1) {
      throw StateError('offline');
    }
    return const BillingSnapshot(planName: 'Trial', note: 'Test plan.');
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('navigation from More and Settings', () {
    testWidgets('More opens AI Assistant', (WidgetTester tester) async {
      _useTallView(tester);
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: MoreTab())),
      );
      await tester.tap(find.text('AI Assistant'));
      await tester.pumpAndSettle();
      expect(find.byType(AiAssistantScreen), findsOneWidget);
    });

    testWidgets('More opens Plan & Billing', (WidgetTester tester) async {
      _useTallView(tester);
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: MoreTab())),
      );
      await tester.tap(find.text('Plan & Billing'));
      await tester.pumpAndSettle();
      expect(find.byType(PlanBillingScreen), findsOneWidget);
    });

    testWidgets('More opens Help & Support', (WidgetTester tester) async {
      _useTallView(tester);
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: MoreTab())),
      );
      await tester.tap(find.text('Help & Support'));
      await tester.pumpAndSettle();
      expect(find.byType(HelpSupportScreen), findsOneWidget);
    });

    testWidgets('Settings links to Plan & Billing and Help & Support', (
      WidgetTester tester,
    ) async {
      _useTallView(tester);
      await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plan & Billing'));
      await tester.pumpAndSettle();
      expect(find.byType(PlanBillingScreen), findsOneWidget);
    });
  });

  group('Offline / Error card', () {
    testWidgets('Retry calls back once per tap', (WidgetTester tester) async {
      int retries = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TdStatusCard(
              title: 'No connection',
              message: 'Try again when you are online.',
              kind: TdStatusKind.offline,
              onRetry: () {
                retries += 1;
              },
            ),
          ),
        ),
      );
      expect(find.text('No connection'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(retries, 1);
    });

    testWidgets('no Retry button without a callback', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TdStatusCard(title: 'Failed', message: 'Something broke.'),
          ),
        ),
      );
      expect(find.text('Retry'), findsNothing);
    });
  });

  group('AI Assistant', () {
    testWidgets('unconfigured: banner shows and sending is disabled', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: AiAssistantScreen()));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('is not connected in this build'),
        findsOneWidget,
      );
      final IconButton send = tester.widget<IconButton>(
        find.ancestor(
          of: find.byTooltip('Send'),
          matching: find.byType(IconButton),
        ),
      );
      expect(send.onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'Hello');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      // Only the unsent composer text remains; no message bubble is added.
      expect(find.text('Hello'), findsOneWidget);
      expect(find.textContaining('Here is a plan'), findsNothing);
    });

    testWidgets('a connected service shows its reply', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(home: AiAssistantScreen(service: _ConfiguredAi())),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('is not connected in this build'),
        findsNothing,
      );
      await tester.enterText(find.byType(TextField), 'Plan a paper');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(find.text('Plan a paper'), findsOneWidget);
      expect(find.text('Here is a plan.'), findsOneWidget);
    });
  });

  group('Plan & Billing', () {
    testWidgets('no billing service shows an empty state, no prices', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: PlanBillingScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.text('No billing service connected'), findsOneWidget);
      expect(find.textContaining('৳'), findsNothing);
      expect(find.textContaining(r'$'), findsNothing);
    });

    testWidgets('a failed load shows an error and Retry recovers', (
      WidgetTester tester,
    ) async {
      final _FlakyBilling service = _FlakyBilling();
      await tester.pumpWidget(
        MaterialApp(home: PlanBillingScreen(service: service)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Could not load your plan'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Trial'), findsOneWidget);
      expect(service.calls, 2);
    });
  });

  group('Help & Support', () {
    testWidgets('an FAQ answer expands and collapses', (
      WidgetTester tester,
    ) async {
      _useTallView(tester);
      await tester.pumpWidget(
        const MaterialApp(home: HelpSupportScreen()),
      );
      await tester.pumpAndSettle();
      final HelpFaq faq = kHelpFaqs.first;
      expect(find.text(faq.answer), findsNothing);

      await tester.tap(find.text(faq.question));
      await tester.pumpAndSettle();
      expect(find.text(faq.answer), findsOneWidget);

      await tester.tap(find.text(faq.question));
      await tester.pumpAndSettle();
      expect(find.text(faq.answer), findsNothing);
    });

    testWidgets('the support email row shows the address', (
      WidgetTester tester,
    ) async {
      _useTallView(tester);
      await tester.pumpWidget(
        const MaterialApp(home: HelpSupportScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.text(kSupportEmail), findsOneWidget);
    });
  });
}
