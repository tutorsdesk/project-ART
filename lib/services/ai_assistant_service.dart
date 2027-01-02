/// Boundary for the AI Assistant. No backend is wired in this build, so the
/// default service never answers and holds no API keys. A future version
/// would call a Supabase Edge Function behind this same interface.

/// One reply from the assistant.
final class AiReply {
  const AiReply(this.text);

  final String text;
}

/// Thrown when the assistant cannot answer. [message] is shown to the user.
final class AiAssistantException implements Exception {
  const AiAssistantException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class AiAssistantService {
  /// False until a real backend is connected. The screen then shows a
  /// not-connected banner and never invents a reply.
  bool get isConfigured;

  /// Sends [prompt] and returns the reply. Throws [AiAssistantException]
  /// when the reply cannot be produced.
  Future<AiReply> ask(String prompt);
}

/// Default service: not connected, so every call fails honestly.
final class UnconfiguredAiAssistantService implements AiAssistantService {
  const UnconfiguredAiAssistantService();

  @override
  bool get isConfigured => false;

  @override
  Future<AiReply> ask(String prompt) async {
    throw const AiAssistantException(
      'AI Assistant is not connected in this build.',
    );
  }
}
