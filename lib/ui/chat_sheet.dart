import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../agent/lab_machine.dart';
import '../agent/templates.dart';
import '../app/lab_controller.dart';
import '../device/voice.dart';

const _navy = Color(0xFF142136);
const _closeNavy = Color(0xFF26374D);
const _bodyBg = Color(0xFFF3F6FB);
const _royalBlue = Color(0xFF2563EB);
const _cardBorder = Color(0xFFE2E8F0);
const _inputBorder = Color(0xFFCBD5E1);
const _textDark = Color(0xFF0F172A);
const _textMuted = Color(0xFF475569);

class ChatButton extends StatelessWidget {
  const ChatButton(this.lab, {required this.onOpen, super.key});
  final LabController lab;
  final void Function(Experiment) onOpen;

  void _openFloatingChat(BuildContext context) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black26,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, _) => _FloatingChatOverlay(
        lab,
        onOpen: onOpen,
      ),
      transitionBuilder: (_, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
            alignment: Alignment.bottomRight,
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => FloatingActionButton(
    backgroundColor: _navy,
    foregroundColor: Colors.white,
    shape: const CircleBorder(),
    tooltip: tr('chatTip', lab.lang),
    onPressed: () => _openFloatingChat(context),
    child: const Icon(Icons.chat_bubble_outline),
  );
}

class _FloatingChatOverlay extends StatelessWidget {
  const _FloatingChatOverlay(this.lab, {required this.onOpen});
  final LabController lab;
  final void Function(Experiment) onOpen;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, keyboard + 16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final panelWidth = min(constraints.maxWidth, 390.0);
              final maxPanelHeight = max(160.0, constraints.maxHeight - 64.0);
              return Align(
                alignment: Alignment.bottomRight,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: panelWidth,
                        maxHeight: maxPanelHeight,
                      ),
                      child: Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: _bodyBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _cardBorder),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ChatSheet(lab, onOpen: onOpen),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Material(
                      color: _closeNavy,
                      shape: const CircleBorder(),
                      elevation: 6,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).pop(),
                        child: const SizedBox(
                          width: 52,
                          height: 52,
                          child: Icon(Icons.close, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class ChatSheet extends StatefulWidget {
  const ChatSheet(this.lab, {required this.onOpen, super.key});
  final LabController lab;
  final void Function(Experiment) onOpen;
  @override
  State<ChatSheet> createState() => _ChatSheetState();
}

class _ChatSheetState extends State<ChatSheet> {
  final _text = TextEditingController();
  LabController get lab => widget.lab;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send(String q) async {
    if (q.trim().isEmpty || lab.busy || lab.answering) return;
    _text.clear();
    final e = await lab.ask(q);
    if (!mounted || e == Experiment.unsupported) return;
    Navigator.pop(context);
    widget.onOpen(e);
  }

  Future<void> _mic() async {
    if (lab.listening) return lab.stopListening();
    HapticFeedback.mediumImpact();
    final q = await lab.hear();
    if (!mounted || q == null) return;
    await _send(q);
  }

  Widget _header(BuildContext context) => Container(
    color: _navy,
    padding: const EdgeInsets.fromLTRB(18, 16, 10, 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('chatTip', lab.lang),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tr('purpose', lab.lang),
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          icon: const Icon(Icons.close_fullscreen, color: Color(0xFFCBD5E1), size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );

  Widget _introCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _cardBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.auto_awesome, color: _royalBlue, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Prayog AI',
                style: const TextStyle(
                  color: _textDark,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2FE),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                lab.aiProblem == null ? lab.llm.name : 'OFFLINE',
                style: const TextStyle(
                  color: Color(0xFF0369A1),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          tr('chatHint', lab.lang),
          style: const TextStyle(
            color: _textMuted,
            fontSize: 13.5,
            height: 1.4,
          ),
        ),
      ],
    ),
  );

  Widget _bubble(BuildContext context, ({bool mine, String text}) m) => Align(
    alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      constraints: const BoxConstraints(maxWidth: 290),
      decoration: BoxDecoration(
        color: m.mine ? _royalBlue : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: m.mine ? null : Border.all(color: _cardBorder),
      ),
      child: Text(
        m.text,
        style: TextStyle(
          color: m.mine ? Colors.white : _textDark,
          fontSize: 14,
          height: 1.38,
        ),
      ),
    ),
  );

  Widget _packCard() => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _cardBorder),
    ),
    child: lab.downloadingVoice
        ? Column(
            children: [
              const LinearProgressIndicator(),
              const SizedBox(height: 6),
              Text(tr('voiceDownloading', lab.lang)),
            ],
          )
        : Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: lab.downloadVoicePack,
                child: Text(tr('voiceDownload', lab.lang)),
              ),
              OutlinedButton(
                onPressed: () {
                  lab.useOnlineVoice();
                  _mic();
                },
                child: Text(tr('voiceOnlineBtn', lab.lang)),
              ),
            ],
          ),
  );

  Widget _composer(BuildContext context, bool typing) {
    final c = Theme.of(context).colorScheme;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _inputBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _text,
                maxLength: 300,
                textInputAction: TextInputAction.send,
                onSubmitted: _send,
                style: const TextStyle(color: _textDark, fontSize: 14),
                decoration: InputDecoration(
                  hintText: tr('chatHint', lab.lang),
                  hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                  counterText: '',
                ),
              ),
            ),
            IconButton(
              tooltip: tr(lab.listening ? 'tapToStop' : 'askVoice', lab.lang),
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              style: lab.listening
                  ? IconButton.styleFrom(
                      backgroundColor: c.error,
                      foregroundColor: c.onError,
                    )
                  : IconButton.styleFrom(foregroundColor: _textMuted),
              icon: Icon(lab.listening ? Icons.stop : Icons.mic, size: 20),
              onPressed: lab.busy || lab.answering ? null : _mic,
            ),
            const SizedBox(width: 4),
            Material(
              color: typing && !lab.busy && !lab.answering
                  ? _royalBlue
                  : const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: typing && !lab.busy && !lab.answering
                    ? () => _send(_text.text)
                    : null,
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(
                    Icons.arrow_forward,
                    size: 18,
                    color: typing ? Colors.white : const Color(0xFF94A3B8),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([lab, _text]),
    builder: (context, _) {
      final typing = _text.text.trim().isNotEmpty;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(context),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              reverse: true,
              padding: const EdgeInsets.all(14),
              children: [
                if (lab.voiceProblem == VoiceProblem.noLanguagePack &&
                    !lab.listening)
                  _packCard(),
                if (lab.listening)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _cardBorder),
                    ),
                    child: Column(
                      children: [
                        Text(
                          tr('listening', lab.lang),
                          style: const TextStyle(
                            color: _royalBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (lab.heard.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            lab.heard,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _textDark,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                for (final m in lab.chat.reversed) _bubble(context, m),
                if (lab.chat.isEmpty) _introCard(),
              ],
            ),
          ),
          if (lab.busy || lab.answering)
            const LinearProgressIndicator(color: _royalBlue, minHeight: 2),
          const Divider(height: 1, color: _cardBorder),
          _composer(context, typing),
        ],
      );
    },
  );
}
