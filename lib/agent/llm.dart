import 'dart:async';
import 'dart:io';

/// Why an AI call did not work. Each has its own sentence for the user.
enum LlmProblem { notSetUp, offline, slow, badKey, badModel, limit, failed }

class LlmException implements Exception {
  const LlmException(this.problem, [this.detail = '']);
  final LlmProblem problem;
  final String detail; // never the key or a reply body
  @override
  String toString() => 'AI ${problem.name} $detail'.trim();
}

LlmProblem problemOf(Object error) => switch (error) {
  LlmException e => e.problem,
  TimeoutException() => LlmProblem.slow,
  SocketException() || HandshakeException() => LlmProblem.offline,
  _ => LlmProblem.failed,
};

abstract class Llm {
  bool get isReady; // all settings present
  String get name; // shown to the user
  Future<Map<String, dynamic>> json(
    String system,
    String user,
    Map<String, dynamic> schema,
  );
  Stream<String> text(String system, String user);
}
