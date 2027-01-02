/// Boundary for plan and billing data. This build has no billing backend and
/// shows no prices. A future version would read the plan from a connected
/// account service behind this same interface.

/// Plan details when a billing backend answers.
final class BillingSnapshot {
  const BillingSnapshot({required this.planName, required this.note});

  final String planName;
  final String note;
}

abstract interface class BillingService {
  /// Returns null when no billing service is connected. That is an honest
  /// empty state, not an error. Throws when a connected service fails.
  Future<BillingSnapshot?> loadPlan();
}

/// Default service: nothing is connected, so there is no plan to show.
final class UnconfiguredBillingService implements BillingService {
  const UnconfiguredBillingService();

  @override
  Future<BillingSnapshot?> loadPlan() async => null;
}
