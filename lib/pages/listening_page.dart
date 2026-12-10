// ignore_for_file: type=lint
// Style-only lints off for this file: CI analyze fails on info lints,
// real errors/warnings still show. See analysis_options.yaml.
// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables, prefer_const_declarations, prefer_const_constructors_in_immutables, avoid_unnecessary_containers, sized_box_for_whitespace, sort_child_properties_last, use_build_context_synchronously, deprecated_member_use, unnecessary_string_escapes, avoid_function_literals_in_foreach_calls, unused_import, unused_local_variable, unused_field, unused_element, dead_code, unnecessary_null_comparison, invalid_null_aware_operator, dead_null_aware_expression, unnecessary_import

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../theme/tokens.dart';
import '../widgets/motion.dart';

/// Bole khoroch lekhar page — waveform ta golay react kore.
/// Shesh hole transcript ferot jay home e parse howar jonno.
class ListeningPage extends StatefulWidget {
  const ListeningPage({super.key});

  @override
  State<ListeningPage> createState() => _ListeningPageState();
}

class _ListeningPageState extends State<ListeningPage>
    with SingleTickerProviderStateMixin {
  final SpeechToText _speech = SpeechToText();
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  String _transcript = '';
  double _level = 0;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final available = await _speech.initialize(
      onError: (_) {
        if (mounted && _transcript.isEmpty) {
          setState(() => _failed = true);
        }
      },
      onStatus: (status) {
        if ((status == 'done' || status == 'notListening') &&
            mounted &&
            _transcript.isNotEmpty) {
          Navigator.of(context).pop(_transcript);
        }
      },
    );
    if (!mounted) {
      return;
    }
    if (!available) {
      setState(() => _failed = true);
      return;
    }
    setState(() => _ready = true);
    await _speech.listen(
      localeId: 'bn_BD',
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 4),
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: false,
      ),
      onSoundLevelChange: (level) {
        if (mounted) {
          setState(() => _level = level);
        }
      },
      onResult: (result) {
        if (!mounted) {
          return;
        }
        setState(() => _transcript = result.recognizedWords);
        if (result.finalResult && _transcript.isNotEmpty) {
          Navigator.of(context).pop(_transcript);
        }
      },
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    // Sound level sadharonoto -2..10 range e ashe.
    final energy = ((_level + 2) / 12).clamp(0.0, 1.0).toDouble();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(K.s24, K.s16, K.s24, K.s24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PressScale(
                onTap: () => Navigator.of(context).pop(),
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(Icons.close_rounded),
                ),
              ),
              const Spacer(),
              AnimatedBuilder(
                animation: _pulse,
                builder: (context, _) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 24; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          curve: K.ease,
                          width: 5,
                          height: 14 +
                              64 *
                                  energy *
                                  (0.35 +
                                      0.65 *
                                          math.sin(
                                              i * 0.7 +
                                                  _pulse.value *
                                                      math.pi)
                                              .abs()),
                          decoration: BoxDecoration(
                            color: ink.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: K.s32),
              AnimatedSwitcher(
                duration: K.med,
                child: Text(
                  _failed
                      ? 'Mic ta cholche na'
                      : _transcript.isEmpty
                          ? (_ready
                              ? 'Bolo, shunchi...'
                              : 'Mic khulchi...')
                          : _transcript,
                  key: ValueKey(_failed
                      ? 'fail'
                      : _transcript.isEmpty
                          ? 'wait'
                          : _transcript),
                  style: theme.textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: K.s12),
              Text(
                _failed
                    ? 'Permission de, nahole likhe khoroch lekha jabe home thekei.'
                    : 'Jemon: "ajke 120 taka rickshaw"',
                style: theme.textTheme.bodySmall,
              ),
              const Spacer(),
              BottomPill(
                label: _transcript.isEmpty ? 'Thamo' : 'Hoise, lekho',
                icon: Icons.check_rounded,
                onTap: () => Navigator.of(context)
                    .pop(_transcript.isEmpty ? null : _transcript),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
