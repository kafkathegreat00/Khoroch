// ignore_for_file: type=lint
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../theme/tokens.dart';
import '../widgets/motion.dart';

/// AI Voice mode. You are in control: nothing auto-saves and
/// nothing auto-stops into a save. Stop when you want, edit the
/// words, retry, then tap Save.
class ListeningPage extends StatefulWidget {
  const ListeningPage({super.key});

  @override
  State<ListeningPage> createState() => _ListeningPageState();
}

class _ListeningPageState extends State<ListeningPage>
    with SingleTickerProviderStateMixin {
  final SpeechToText _speech = SpeechToText();
  final TextEditingController _text = TextEditingController();
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  bool _ready = false;
  bool _listening = false;
  bool _failed = false;
  String _status = 'Opening the mic…';
  double _level = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final available = await _speech.initialize(
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _listening = false;
          if (_text.text.trim().isEmpty) {
            _failed = true;
            _status = 'Mic stopped. Tap the mic to try again.';
          } else {
            _status = 'Paused. Edit, retry, or save.';
          }
        });
      },
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'listening') {
          setState(() {
            _listening = true;
            _status = 'Listening… speak in Bangla or English';
          });
        } else if (status == 'done' || status == 'notListening') {
          // Engine paused on its own — we do NOT save. The user decides.
          setState(() {
            _listening = false;
            _status = _text.text.trim().isEmpty
                ? 'Tap the mic and speak'
                : 'Paused. Edit, retry, or save.';
          });
        }
      },
    );
    if (!mounted) return;
    if (!available) {
      setState(() {
        _failed = true;
        _status = 'Microphone is not available. You can type instead.';
      });
      return;
    }
    setState(() => _ready = true);
    await _startListening();
  }

  Future<void> _startListening() async {
    if (!_ready || _listening) return;
    setState(() {
      _failed = false;
      _status = 'Listening… speak in Bangla or English';
    });
    await _speech.listen(
      localeId: 'bn_BD',
      listenFor: const Duration(minutes: 2),
      pauseFor: const Duration(seconds: 12),
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: false,
        listenMode: ListenMode.dictation,
      ),
      onSoundLevelChange: (level) {
        if (mounted) setState(() => _level = level);
      },
      onResult: (result) {
        if (!mounted) return;
        // Words land in the editable field — never auto-saved.
        _text.value = TextEditingValue(
          text: result.recognizedWords,
          selection:
              TextSelection.collapsed(offset: result.recognizedWords.length),
        );
        setState(() {});
      },
    );
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    if (!mounted) return;
    setState(() {
      _listening = false;
      _status = _text.text.trim().isEmpty
          ? 'Tap the mic and speak'
          : 'Paused. Edit, retry, or save.';
    });
  }

  Future<void> _retry() async {
    HapticFeedback.selectionClick();
    await _speech.stop();
    _text.clear();
    setState(() {
      _listening = false;
      _level = 0;
    });
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await _startListening();
  }

  @override
  void dispose() {
    _pulse.dispose();
    _text.dispose();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final energy = ((_level + 2) / 12).clamp(0.0, 1.0).toDouble();
    final hasText = _text.text.trim().isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(K.s24, K.s16, K.s24, K.s24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PressScale(
                    onTap: () => Navigator.of(context).pop(),
                    child: const SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(Icons.close_rounded),
                    ),
                  ),
                  Text('AI Voice', style: theme.textTheme.titleMedium),
                  const Spacer(),
                  AnimatedSwitcher(
                    duration: K.fast,
                    child: _listening
                        ? Row(
                            key: const ValueKey('live'),
                            children: [
                              _LiveDot(color: ink.danger),
                              const SizedBox(width: K.s8),
                              Text('LIVE', style: theme.textTheme.labelSmall),
                            ],
                          )
                        : Text('PAUSED',
                            key: const ValueKey('paused'),
                            style: theme.textTheme.labelSmall),
                  ),
                ],
              ),
              const Spacer(),
              // Waveform + pulse rings react to your voice.
              Center(
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, _) {
                    return SizedBox(
                      height: 150,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          for (var ring = 0; ring < 2; ring++)
                            Opacity(
                              opacity: _listening
                                  ? (0.22 - ring * 0.08) *
                                      (1 - ((_pulse.value + ring * 0.5) % 1))
                                  : 0,
                              child: Container(
                                width: 92 +
                                    64 * ((_pulse.value + ring * 0.5) % 1),
                                height: 92 +
                                    64 * ((_pulse.value + ring * 0.5) % 1),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: ink.primary, width: 1.6),
                                ),
                              ),
                            ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              for (var i = 0; i < 21; i++) ...[
                                if (i > 0) const SizedBox(width: 4),
                                AnimatedContainer(
                                  duration:
                                      const Duration(milliseconds: 110),
                                  curve: K.ease,
                                  width: 5,
                                  height: _listening
                                      ? 14 +
                                          78 *
                                              (0.18 + energy) *
                                              (0.35 +
                                                  0.65 *
                                                      math
                                                          .sin(i * 0.65 +
                                                              _pulse.value *
                                                                  math.pi *
                                                                  2)
                                                          .abs())
                                      : 14,
                                  decoration: BoxDecoration(
                                    color: _listening
                                        ? ink.primary
                                        : ink.surface2,
                                    borderRadius:
                                        BorderRadius.circular(999),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: K.s24),
              AnimatedSwitcher(
                duration: K.med,
                child: Text(
                  _status,
                  key: ValueKey(_status),
                  style: theme.textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: K.s8),
              Text(
                'Try: “gari bhara na na, cigarette 60 taka” — '
                'the AI keeps only your final words.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: K.s24),
              // Editable transcript — fix anything before saving.
              AnimatedContainer(
                duration: K.med,
                curve: K.ease,
                padding: const EdgeInsets.symmetric(
                    horizontal: K.s16, vertical: K.s8),
                decoration: BoxDecoration(
                  color: ink.surface,
                  borderRadius: BorderRadius.circular(K.r16),
                  border: Border.all(
                    color: _listening
                        ? ink.primary.withValues(alpha: 0.45)
                        : Colors.transparent,
                    width: 1.4,
                  ),
                ),
                child: TextField(
                  controller: _text,
                  maxLines: 3,
                  minLines: 1,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(fontSize: 17),
                  decoration: const InputDecoration(
                    hintText: 'Your words will appear here…',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: PressScale(
                      onTap: _retry,
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          color: ink.surface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.refresh_rounded,
                                color: ink.text, size: 21),
                            const SizedBox(width: K.s8),
                            Text('Retry',
                                style: theme.textTheme.titleMedium),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: K.s12),
                  PressScale(
                    shrink: 0.92,
                    onTap: _failed && !_ready
                        ? null
                        : (_listening ? _stopListening : _startListening),
                    child: AnimatedContainer(
                      duration: K.med,
                      curve: K.ease,
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: _listening ? ink.danger : ink.surface,
                        shape: BoxShape.circle,
                      ),
                      child: AnimatedSwitcher(
                        duration: K.fast,
                        transitionBuilder: (child, anim) =>
                            ScaleTransition(scale: anim, child: child),
                        child: Icon(
                          _listening
                              ? Icons.stop_rounded
                              : Icons.mic_rounded,
                          key: ValueKey(_listening),
                          color: _listening ? Colors.white : ink.text,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: K.s12),
              BottomPill(
                label: hasText ? 'Save expense' : 'Speak first',
                icon: Icons.check_rounded,
                onTap: hasText
                    ? () => Navigator.of(context).pop(_text.text.trim())
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveDot extends StatefulWidget {
  final Color color;
  const _LiveDot({required this.color});

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Opacity(
        opacity: 0.35 + 0.65 * _c.value,
        child: Container(
          width: 9,
          height: 9,
          decoration:
              BoxDecoration(color: widget.color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
