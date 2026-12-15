import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../agent/lab_machine.dart';
import '../agent/templates.dart';
import '../app/lab_controller.dart';
import '../app/recording.dart';
import '../app/session_store.dart';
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

  @override
  void initState() {
    super.initState();
    loadRecordings().then((r) {
      if (mounted) setState(() => _recordings = r);
    });
  }
  LabController get lab => widget.lab;

  void _open(Experiment e, {bool eyesFree = false}) {
    if (e == Experiment.unsupported) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => e == Experiment.magnet ? MagnetScreen(lab) : RunScreen(lab, eyesFree: eyesFree),
      ),
    );
  }

  Future<void> _ask(String q) async {
    if (q.trim().isEmpty) return;
    final e = await lab.ask(q);
    if (mounted) _open(e);
  }

  Future<void> _listen() async {
    final q = await lab.voice.listen(lang: lab.lang);
    if (!mounted) return;
    if (q == null) return lab.say(tr('notHeard', lab.lang));
    _question.text = q;
    await _ask(q);
  }

  Widget _button(String label, IconData icon, VoidCallback onPressed) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: FilledButton.tonalIcon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: lab,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: const Text('Prayog'),
        actions: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'hi', label: Text('हिं')),
              ButtonSegment(value: 'en', label: Text('EN')),
            ],
            selected: {lab.lang},
            onSelectionChanged: (s) => lab.setLang(s.first),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: IconButton.filled(
              iconSize: 64,
              tooltip: 'Ask by voice',
              onPressed: lab.busy ? null : _listen,
              icon: const Icon(Icons.mic),
            ),
          ),
          TextField(
            controller: _question,
            decoration: const InputDecoration(labelText: 'या सवाल लिखें / or type a question'),
            onSubmitted: _ask,
          ),
          if (lab.busy) const LinearProgressIndicator(),
          Text(
            lab.aiProblem == null ? 'AI: ${lab.llm.name} (online)' : tr('ai_${lab.aiProblem!.name}', lab.lang),
          ),
          Text(tr('aiNotice', lab.lang), style: Theme.of(context).textTheme.bodySmall),
          if (lab.said.isNotEmpty) Text(lab.said.last),
          const SizedBox(height: 16),
          _button('Pendulum / लोलक', Icons.timelapse, () {
            lab.start(Experiment.pendulum);
            _open(Experiment.pendulum);
          }),
          _button('Eyes-free pendulum / बिना देखे', Icons.hearing, () {
            lab.start(Experiment.pendulum);
            _open(Experiment.pendulum, eyesFree: true);
          }),
          _button('Magnet / चुंबक', Icons.explore, () {
            lab.start(Experiment.magnet);
            _open(Experiment.magnet);
          }),
          if (_recordings.isNotEmpty)
            _button(tr('replayButton', lab.lang), Icons.replay, () {
              lab.start(Experiment.pendulum);
              Navigator.push(context, MaterialPageRoute(builder: (_) => RunScreen(lab, replay: _recordings)));
            }),
          _button(
            'Records / रिकॉर्ड',
            Icons.folder,
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecordsScreen(lab))),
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
    final path = await lab.native.writePdf('Prayog practical record: ${s.title}', [
      ['Date', s.when.toString().substring(0, 16)],
      ['Question', s.question.isEmpty ? '-' : s.question],
      ['Observations, result and conclusion', s.lines.join('\n')],
    ], s.plot);
    await SharePlus.instance.share(ShareParams(files: [XFile(path, mimeType: 'application/pdf')]));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Records')),
    body: FutureBuilder(
      future: lab.store.list(),
      builder: (context, snap) => ListView(
        children: [
          for (final s in snap.data ?? <Session>[])
            ListTile(
              title: Text(s.title),
              subtitle: Text(s.when.toString().substring(0, 16)),
              trailing: IconButton(
                tooltip: 'Share PDF',
                icon: const Icon(Icons.picture_as_pdf),
                onPressed: () => _share(s),
              ),
            ),
          if (snap.data?.isEmpty ?? false) const ListTile(title: Text('No records yet')),
        ],
      ),
    ),
  );
}
