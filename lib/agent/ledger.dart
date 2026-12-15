class LedgerEntry {
  const LedgerEntry(this.id, this.label, this.value, this.unit, this.source);
  final String id, label, unit, source; // source = run id
  final double value;
}

class AuditEvent {
  AuditEvent(this.kind, this.detail, {DateTime? at, this.runId})
    : at = at ?? DateTime.now();
  final DateTime at;
  final String kind, detail; // kind: tool | llm | blocked | template | check
  final String? runId;
  String get resultHash {
    var h = 0x811c9dc5;
    for (final c in detail.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
    }
    return h.toRadixString(16).padLeft(8, '0');
  }
}

class Ledger {
  final List<LedgerEntry> entries = [];
  final List<AuditEvent> events = [];
  void add(LedgerEntry e) => entries.add(e);
  void log(AuditEvent e) => events.add(e);
  void clear() {
    entries.clear();
    events.clear();
  }
}
