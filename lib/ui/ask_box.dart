import 'package:flutter/material.dart';

import '../agent/templates.dart';
import '../app/lab_controller.dart';

/// A question about the finished result, by typing or voice.
class AskBox extends StatefulWidget {
  const AskBox(this.lab, {super.key});
  final LabController lab;
  @override
  State<AskBox> createState() => _AskBoxState();
}

class _AskBoxState extends State<AskBox> {
  final _text = TextEditingController();
  LabController get lab => widget.lab;

  Future<void> _send(String q) async {
    _text.clear();
    await lab.askAbout(q);
  }

  Future<void> _listen() async {
    final q = await lab.voice.listen(lang: lab.lang);
    if (!mounted) return;
    q == null ? await lab.say(tr('notHeard', lab.lang)) : await _send(q);
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: TextField(
          controller: _text,
          maxLength: 300,
          enabled: !lab.answering,
          onSubmitted: _send,
          decoration: InputDecoration(
            labelText: tr('askHint', lab.lang),
            counterText: '',
          ),
        ),
      ),
      IconButton(
        tooltip: tr('askVoice', lab.lang),
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: const Icon(Icons.mic),
        onPressed: lab.answering ? null : _listen,
      ),
    ],
  );
}

/// What was said, newest first. AI lines and fixed lines are labelled with text and an icon.
List<Widget> sayCards(LabController lab) => [
  for (var i = lab.said.length - 1; i >= 0; i--)
    Card(
      child: ListTile(
        leading: Icon(lab.saidAi[i] ? Icons.smart_toy : Icons.straighten),
        title: Text(lab.said[i]),
        subtitle: Text(
          tr(lab.saidAi[i] ? 'labelAi' : 'labelMeasured', lab.lang),
        ),
      ),
    ),
];
