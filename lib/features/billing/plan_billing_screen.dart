import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../services/billing_service.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_status_card.dart';
import '../../widgets/td_ui.dart';

enum _PlanLoad { loading, notConnected, failed, loaded }

/// Plan & Billing. Shows the current plan when a billing service answers,
/// an empty state when none is connected, and an error with Retry when a
/// connected service fails. No prices are shown in this build.
class PlanBillingScreen extends StatefulWidget {
  const PlanBillingScreen({
    this.service = const UnconfiguredBillingService(),
    super.key,
  });

  final BillingService service;

  @override
  State<PlanBillingScreen> createState() => _PlanBillingScreenState();
}

class _PlanBillingScreenState extends State<PlanBillingScreen> {
  _PlanLoad _state = _PlanLoad.loading;
  BillingSnapshot? _snapshot;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// Shows the spinner, then loads again. Used by Retry.
  void _retry() {
    setState(() => _state = _PlanLoad.loading);
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final BillingSnapshot? snapshot = await widget.service.loadPlan();
      if (!mounted) {
        return;
      }
      setState(() {
        _snapshot = snapshot;
        _state = snapshot == null ? _PlanLoad.notConnected : _PlanLoad.loaded;
      });
    } on Object {
      if (mounted) {
        setState(() => _state = _PlanLoad.failed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Plan & Billing')),
      body: ListView(
        padding: const EdgeInsets.all(TdSpace.md),
        children: <Widget>[
          _planArea(),
          const SizedBox(height: TdSpace.lg),
          const _SectionLabel('What this build includes'),
          const TdCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                const _FeatureRow(
                  label: 'Papers and question editor',
                  status: 'On this device',
                  available: true,
                ),
                const Divider(height: 1, color: TdColors.hairline),
                const _FeatureRow(
                  label: 'OMR sheet printing',
                  status: 'On this device',
                  available: true,
                ),
                const Divider(height: 1, color: TdColors.hairline),
                const _FeatureRow(
                  label: 'OMR batch scanning',
                  status: 'On this device',
                  available: true,
                ),
                const Divider(height: 1, color: TdColors.hairline),
                const _FeatureRow(
                  label: 'Sync across devices',
                  status: 'Not available yet',
                  available: false,
                ),
                const Divider(height: 1, color: TdColors.hairline),
                const _FeatureRow(
                  label: 'Shared team accounts',
                  status: 'Not available yet',
                  available: false,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _planArea() {
    switch (_state) {
      case _PlanLoad.loading:
        return const Padding(
          padding: EdgeInsets.all(TdSpace.lg),
          child: Center(child: CircularProgressIndicator()),
        );
      case _PlanLoad.failed:
        return TdCard(
          child: TdStatusCard(
            title: 'Could not load your plan',
            message: 'Check your connection and try again.',
            onRetry: _retry,
          ),
        );
      case _PlanLoad.notConnected:
        return const _PlanCard(
          icon: PhosphorIconsRegular.cloudSlash,
          title: 'No billing service connected',
          message: 'This build has no billing service, so no plan or payment '
              'details are shown here.',
        );
      case _PlanLoad.loaded:
        final BillingSnapshot snapshot = _snapshot!;
        return _PlanCard(
          icon: PhosphorIconsRegular.creditCard,
          title: snapshot.planName,
          message: snapshot.note,
        );
    }
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return TdCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          PhosphorIcon(icon, color: TdColors.emerald),
          const SizedBox(width: TdSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Current plan',
                  style: TextStyle(color: TdColors.textSecondary),
                ),
                const SizedBox(height: TdSpace.xs),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: TdColors.textPrimary,
                  ),
                ),
                const SizedBox(height: TdSpace.xs),
                Text(
                  message,
                  style: const TextStyle(color: TdColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.label,
    required this.status,
    required this.available,
  });

  final String label;
  final String status;
  final bool available;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: PhosphorIcon(
        available
            ? PhosphorIconsRegular.checkCircle
            : PhosphorIconsRegular.info,
        color: available ? TdColors.emerald : TdColors.textSecondary,
      ),
      title: Text(label),
      trailing: Text(
        status,
        style: TextStyle(
          color: available ? TdColors.emerald : TdColors.textSecondary,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: TdSpace.sm),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: TdColors.textSecondary,
        ),
      ),
    );
  }
}
