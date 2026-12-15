import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../agent/lab_machine.dart';
import '../agent/templates.dart';
import '../app/lab_controller.dart';
import '../app/recording.dart';
import '../app/session_store.dart';
import '../device/voice.dart';
import 'magnet_screen.dart';
import 'run_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen(this.lab, {super.key});
  final LabController lab;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _question = TextEditingController();
  List<Recording> _recordings = [];
  LabController get lab => widget.lab;

  @override
  void initState() {
    super.initState();
    loadRecordings().then((r) {
      if (mounted) setState(() => _recordings = r);
    });
  }

  void _open(Experiment e, {bool eyesFree = false}) {
    if (e == Experiment.unsupported) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => e == Experiment.magnet
            ? MagnetScreen(lab)
            : RunScreen(lab, eyesFree: eyesFree),
      ),
    );
  }

  Future<void> _ask(String q) async {
    if (q.trim().isEmpty) return;
    final e = await lab.ask(q);
    if (mounted) _open(e);
  }

  Future<void> _listen() async {
    if (lab.listening) return lab.stopListening();
    HapticFeedback.mediumImpact(); // a buzz when the microphone opens
    final q = await lab.hear();
    if (!mounted || q == null) return;
    _question.text = q;
    await _ask(q);
  }

  Widget _card(String label, IconData icon, VoidCallback onPressed) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: FilledButton.tonalIcon(
      onPressed: lab.busy ? null : onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: lab,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Prayog')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'hi', label: Text('हिं')),
                ButtonSegment(value: 'en', label: Text('EN')),
              ],
              selected: {lab.lang},
              onSelectionChanged: (s) => lab.setLang(s.first),
            ),
          ),
          Text(
            tr('purpose', lab.lang),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (lab.listening)
                  const SizedBox(
                    width: 120,
                    height: 120,
                    child: CircularProgressIndicator(strokeWidth: 6),
                  ),
                IconButton.filled(
                  iconSize: 64,
                  constraints: const BoxConstraints(
                    minWidth: 96,
                    minHeight: 96,
                  ),
                  style: lab.listening
                      ? IconButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.error,
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .onError,
                        )
                      : null,
                  tooltip: tr(
                    lab.listening ? 'tapToStop' : 'askVoice',
                    lab.lang,
                  ),
                  onPressed: lab.busy ? null : _listen,
                  icon: Icon(lab.listening ? Icons.stop : Icons.mic),
                ),
              ],
            ),
          ),
          if (lab.listening) ...[
            Text(
              tr('listening', lab.lang),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (lab.heard.isNotEmpty)
              Text(
                lab.heard,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
          ],
          if (lab.voiceProblem == VoiceProblem.noLanguagePack &&
              !lab.listening)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (lab.downloadingVoice) ...[
                      const LinearProgressIndicator(),
                      Text(tr('voiceDownloading', lab.lang)),
                    ] else ...[
                      FilledButton(
                        onPressed: lab.downloadVoicePack,
                        child: Text(tr('voiceDownload', lab.lang)),
                      ),
                      OutlinedButton(
                        onPressed: () {
                          lab.useOnlineVoice();
                          _listen();
                        },
                        child: Text(tr('voiceOnlineBtn', lab.lang)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          TextField(
            controller: _question,
            decoration: InputDecoration(
              labelText: tr('questionHint', lab.lang),
            ),
            onSubmitted: _ask,
          ),
          if (lab.busy) const LinearProgressIndicator(),
          if (lab.caption.isNotEmpty) Text(lab.caption),
          const SizedBox(height: 12),
          _card(tr('cardPendulum', lab.lang), Icons.timelapse, () {
            lab.start(Experiment.pendulum);
            _open(Experiment.pendulum);
          }),
          _card(tr('cardEyesFree', lab.lang), Icons.hearing, () {
            lab.start(Experiment.pendulum);
            _open(Experiment.pendulum, eyesFree: true);
          }),
          _card(tr('cardMagnet', lab.lang), Icons.explore, () {
            lab.start(Experiment.magnet);
            _open(Experiment.magnet);
          }),
          _card(
            tr('cardRecords', lab.lang),
            Icons.folder,
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => RecordsScreen(lab)),
            ),
          ),
          if (_recordings.isNotEmpty)
            _card(tr('replayButton', lab.lang), Icons.replay, () {
              lab.start(Experiment.pendulum);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RunScreen(lab, replay: _recordings),
                ),
              );
            }),
          const SizedBox(height: 12),
          Text(
            lab.aiProblem == null
                ? aiOnline(lab.llm.name, lab.lang)
                : tr('ai_${lab.aiProblem!.name}', lab.lang),
          ),
          if (lab.voiceOnline) Text(tr('voiceOnlineNotice', lab.lang)),
          Text(
            tr('aiNotice', lab.lang),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );
}

class RecordsScreen extends StatelessWidget {
  const RecordsScreen(this.lab, {super.key});
  final LabController lab;

  Future<void> _share(Session s) async {
    final axes = recordAxes(s, s.lang);
    final path = await lab.native.writePdf(
      '${tr('pdfTitle', s.lang)}: ${s.title}',
      recordSections(s),
      s.plot,
      recordPlotAfter(s),
      axes.$1,
      axes.$2,
    );
    await SharePlus.instance.share(
      ShareParams(files: [XFile(path, mimeType: 'application/pdf')]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('recordsTitle', lab.lang))),
    body: FutureBuilder(
      future: lab.store.list(),
      builder: (context, snap) => ListView(
        children: [
          for (final s in snap.data ?? <Session>[])
            ListTile(
              title: Text(s.title),
              subtitle: Text(s.when.toString().substring(0, 16)),
              trailing: IconButton(
                tooltip: tr('shareTip', lab.lang),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.picture_as_pdf),
                onPressed: () => _share(s),
              ),
            ),
          if (snap.data?.isEmpty ?? false)
            ListTile(title: Text(tr('noRecords', lab.lang))),
        ],
      ),
    ),
  );
}
