// ignore_for_file: type=lint, deprecated_member_use
import 'dart:math' as math;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models/expense.dart';
import '../services/command.dart';
import '../services/groq.dart';
import '../services/voice_transcribe.dart';
import '../services/parser.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/category_picker.dart';
import '../widgets/motion.dart';
import '../widgets/salu_icons.dart';

/// AI Voice mode. You are in control: nothing auto-saves and
/// nothing auto-stops into a save. Stop when you want, edit the
/// words, fix each entry's amount / title / category, retry,
/// then tap Save. Commands ("delete last", "how much on food?")
/// are understood and acted on too.
/// Pops with a short result message for the home snackbar.
class ListeningPage extends StatefulWidget {
  final Store store;
  const ListeningPage({super.key, required this.store});

  @override
  State<ListeningPage> createState() => _ListeningPageState();
}

/// One parsed entry being reviewed before save.
class _Draft {
  final ParsedEntry source;
  final TextEditingController amount;
  final TextEditingController note;
  String categoryId;
  DateTime date;

  _Draft(this.source, this.categoryId)
      : amount =
            TextEditingController(text: source.amount.round().toString()),
        note = TextEditingController(text: source.note),
        date = source.date;

  void dispose() {
    amount.dispose();
    note.dispose();
  }
}

bool _looksLikeCommand(String text) {
  final t = text.trim().toLowerCase();
  if (t.isEmpty) return false;
  if (t.contains('?')) return true;
  const starts = [
    'delete', 'remove', 'edit', 'change', 'update', 'pin', 'unpin',
    'set ', 'show', 'list', 'how much', 'how many', 'total', 'undo',
    'mark', 'settle', 'add category', 'create category', 'rename',
    'move', 'make it', 'koto', 'koto taka',
  ];
  for (final s in starts) {
    if (t.startsWith(s)) return true;
  }
  const contains = [
    'delete last', 'remove last', 'last expense', 'set budget',
    'how much did', 'how much have', 'ajke koto', 'ei mashe koto',
    'this month on', 'spent on',
  ];
  for (final s in contains) {
    if (t.contains(s)) return true;
  }
  return false;
}

class _ListeningPageState extends State<ListeningPage>
    with SingleTickerProviderStateMixin {
  final SpeechToText _speech = SpeechToText();
  // Whisper path: the mic is ALSO recorded to a file while the
  // on-device engine gives a live preview. On stop, the file goes
  // to Groq Whisper (whisper-large-v3-turbo, language bn) which
  // understands regional/dialectal Bangla far better than the
  // on-device bn_BD engine. No key / no net / Whisper error:
  // the on-device words stay as the fallback.
  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<Amplitude>? _ampSub;
  String? _recordingPath;
  bool _transcribing = false;
  // True while the page itself is stopping the engine on purpose
  // (explicit stop tap / Save / Retry): the on-device engine's
  // `done` status must NOT fire a second, duplicate transcription.
  bool _suppressAutoTranscribe = false;
  // Guards _handleAutoPause against re-entry from repeated
  // `done` / `notListening` / error callbacks for one utterance.
  bool _handlingAutoPause = false;
  final TextEditingController _text = TextEditingController();
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  bool _ready = false;
  bool _listening = false;
  bool _failed = false;
  bool _busy = false;
  bool _draftTouched = false;
  String _status = 'Opening the mic…';
  String? _reply;
  String? _error;
  double _level = 0;
  List<_Draft> _drafts = [];

  Store get store => widget.store;

  @override
  void initState() {
    super.initState();
    _init();
  }

  GroqService _groq() => GroqService(
        store.groqApiKey,
        preferredModel: store.groqModel.isEmpty ? null : store.groqModel,
        onModelUsed: (m) => store.setGroqModel(m),
      );

  /// Rebuild the review drafts from the transcript — unless the
  /// user already edited a draft by hand (then their edits win
  /// until they tap Re-read).
  void _syncDrafts() {
    if (_draftTouched) return;
    final text = _text.text.trim();
    final entries =
        (text.isEmpty || _looksLikeCommand(text)) ? const <ParsedEntry>[] : parseLocallyAll(text);
    for (final d in _drafts) {
      d.dispose();
    }
    _drafts = [
      for (final e in entries)
        _Draft(
          e,
          store.categories.any((c) => c.id == e.categoryId)
              ? e.categoryId
              : 'other',
        ),
    ];
  }

  Future<void> _init() async {
    final available = await _speech.initialize(
      onError: (error) {
        if (!mounted) return;
        final wasListening = _listening;
        setState(() {
          _listening = false;
          if (_text.text.trim().isEmpty) {
            _failed = true;
            _status = 'Mic stopped. Tap the mic to try again.';
          } else {
            _status = 'Paused. Review, then save.';
          }
        });
        // The engine errored mid-utterance: whatever was recorded
        // still goes to Whisper instead of being thrown away.
        unawaited(_handleAutoPause(wasListening: wasListening));
      },
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'listening') {
          setState(() {
            _listening = true;
            _status = 'Listening…';
          });
        } else if (status == 'done' || status == 'notListening') {
          // Engine paused on its own (~12s silence) — we do NOT
          // save, but the recording DOES go to Whisper now. This
          // was the v4.2.0 bug: the pause only flipped the label
          // to PAUSED, Whisper never ran, and the next mic tap
          // started a fresh listen that overwrote the recording.
          final wasListening = _listening;
          setState(() {
            _listening = false;
            _status = _text.text.trim().isEmpty
                ? 'Tap the mic and speak'
                : 'Paused. Review, then save.';
          });
          unawaited(_handleAutoPause(wasListening: wasListening));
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
    if (!_ready || _listening || _busy) return;
    setState(() {
      _failed = false;
      _reply = null;
      _error = null;
      _status = 'Listening…';
    });
    // Record to a file for Whisper — and VERIFY it actually
    // started. In v4.2.0 a failed start was swallowed silently
    // (catch -> _recordingPath = null), so Whisper had nothing
    // to transcribe and the user just saw nothing written.
    var permissionGranted = false;
    var recording = false;
    try {
      permissionGranted = await _recorder.hasPermission();
      if (permissionGranted) {
        final dir = await getTemporaryDirectory();
        _recordingPath =
            '${dir.path}/khoroch-voice-${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _recorder.start(
          const RecordConfig(encoder: AudioEncoder.aacLc),
          path: _recordingPath!,
        );
        recording = await _recorder.isRecording();
        if (recording) {
          await _ampSub?.cancel();
          _ampSub = _recorder
              .onAmplitudeChanged(const Duration(milliseconds: 150))
              .listen((amp) {
            if (!mounted || !_listening) return;
            // dB roughly -60..0 -> the 0..12 range the orb expects.
            setState(() => _level = ((amp.current + 60) / 5).clamp(0, 12));
          });
        }
      }
    } catch (_) {
      recording = false;
    }
    if (!recording) {
      _recordingPath = null;
      final problem = recorderStartProblem(
        hasPermission: permissionGranted,
        isRecording: recording,
      );
      if (mounted && problem != null) {
        setState(() => _error = problem);
      }
    }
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
        _syncDrafts();
        setState(() {});
      },
    );
  }

  /// Stop the recorder and return the file path it wrote (or the
  /// path we asked it to write to), or null when nothing was
  /// recorded. Cancels the amplitude stream either way.
  Future<String?> _stopRecorder() async {
    String? stoppedPath;
    try {
      stoppedPath = await _recorder.stop();
    } catch (_) {
      stoppedPath = null;
    }
    await _ampSub?.cancel();
    final path = stoppedPath ?? _recordingPath;
    _recordingPath = null;
    return path;
  }

  /// The on-device engine paused/errored on its own: stop the
  /// recorder and send what was captured to Whisper. This is the
  /// fix for "I spoke, nothing was written" — in v4.2.0 this
  /// path did not exist, so an auto-pause simply stranded the
  /// recording and the next mic tap overwrote it.
  Future<void> _handleAutoPause({required bool wasListening}) async {
    if (!shouldTranscribeOnAutoPause(
      wasListening: wasListening,
      suppressAutoTranscribe: _suppressAutoTranscribe,
      alreadyTranscribing: _transcribing || _handlingAutoPause,
      recordingPath: _recordingPath,
    )) {
      return;
    }
    _handlingAutoPause = true;
    try {
      final path = await _stopRecorder();
      if (!mounted) return;
      await _transcribeRecording(path);
    } finally {
      _handlingAutoPause = false;
    }
  }

  Future<void> _stopListening() async {
    // The engine's `done` status fires when we stop it ourselves:
    // suppress the auto-pause handler or the same recording gets
    // transcribed twice.
    _suppressAutoTranscribe = true;
    await _speech.stop();
    final recordedPath = await _stopRecorder();
    _suppressAutoTranscribe = false;
    if (!mounted) return;
    setState(() {
      _listening = false;
      _level = 0;
      _status = _text.text.trim().isEmpty
          ? 'Tap the mic and speak'
          : 'Paused. Review, then save.';
    });
    await _transcribeRecording(recordedPath);
  }

  /// Send the recorded audio to Groq Whisper and replace the
  /// transcript with its (usually far better) Bangla text.
  /// On-device words are kept as fallback, and a Whisper failure
  /// is shown — never silently kept as if it worked.
  Future<void> _transcribeRecording(String? path) async {
    // Trap #1 from v4.2.0, fixed: a null/missing/empty recording
    // used to return silently, so the user saw nothing written
    // and no message at all. Now it always says why.
    final file = path == null ? null : File(path);
    final problem = recordingProblem(
      path: path,
      exists: file?.existsSync() ?? false,
      sizeBytes: file != null && file.existsSync() ? file.lengthSync() : 0,
    );
    if (problem != null) {
      if (!mounted) return;
      setState(() {
        _error = '$problem Tap Retry and speak again.';
        _status = _text.text.trim().isEmpty
            ? 'Tap the mic and speak'
            : 'Paused. Review, then save.';
      });
      return;
    }
    // recordingProblem already returned for a null path; this
    // narrows the type for the analyzer.
    if (path == null) return;
    // Even if the on-device engine heard nothing, still try
    // Whisper — it often catches a whole dialect utterance the
    // on-device engine missed entirely.
    if (store.groqApiKey.trim().isEmpty) {
      if (!mounted) return;
      setState(() {
        _error = 'Add a Groq key in Settings for better Bangla '
            'voice — using on-device words for now.';
      });
      return;
    }
    if (_transcribing) return;
    setState(() {
      _transcribing = true;
      _status = 'Whisper sunche…';
      _error = null;
    });
    final result = await _groq().transcribeAudio(path);
    if (!mounted) return;
    setState(() => _transcribing = false);
    final text = result.text;
    if (text != null && text.trim().isNotEmpty) {
      final before = _text.text.trim();
      _draftTouched = false;
      _text.value = TextEditingValue(
        text: text.trim(),
        selection: TextSelection.collapsed(offset: text.trim().length),
      );
      _syncDrafts();
      setState(() {
        _status = before.isEmpty || before != text.trim()
            ? 'Whisper heard it — review, then save.'
            : 'Paused. Review, then save.';
      });
      return;
    }
    // Whisper failed: keep the on-device words, say so clearly.
    setState(() {
      _error =
          '${result.error ?? 'Whisper did not work.'} Using on-device '
          'words instead — edit them if they are wrong.';
      _status = _text.text.trim().isEmpty
          ? 'Tap the mic and speak'
          : 'Paused. Review, then save.';
    });
  }

  Future<void> _retry() async {
    HapticFeedback.selectionClick();
    // Discarding this take on purpose: suppress the auto-pause
    // transcription so the old recording is not sent to Whisper.
    _suppressAutoTranscribe = true;
    await _speech.stop();
    await _stopRecorder();
    _suppressAutoTranscribe = false;
    _text.clear();
    setState(() {
      _listening = false;
      _level = 0;
      _draftTouched = false;
      _reply = null;
      _error = null;
      _syncDrafts();
    });
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (mounted) await _startListening();
  }

  Future<bool> _confirmActions(List<AiAction> actions) async {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ink.bg,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(K.r28)),
        title: Text('Do this?', style: theme.textTheme.headlineMedium),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final a in actions)
              Padding(
                padding: const EdgeInsets.only(bottom: K.s12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SaluIcon(
                      a.destructive
                          ? SaluIconKind.delete
                          : SaluIconKind.spark,
                      size: 20,
                      color: a.destructive ? ink.danger : ink.primary,
                    ),
                    const SizedBox(width: K.s12),
                    Expanded(
                        child: Text(a.summary,
                            style: theme.textTheme.bodyMedium)),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel', style: TextStyle(color: ink.textMuted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ink.primary,
              foregroundColor: ink.onPrimary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Do it'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _save() async {
    final text = _text.text.trim();
    if (text.isEmpty || _busy || _transcribing) return;
    // Saving the reviewed text as-is: suppress the auto-pause
    // transcription so the recording is not sent after Save.
    _suppressAutoTranscribe = true;
    await _speech.stop();
    await _stopRecorder();
    _suppressAutoTranscribe = false;
    if (!mounted) return;
    setState(() => _listening = false);

    // Reviewed entries save exactly as shown — chosen category,
    // edited amount and title all win.
    if (_drafts.isNotEmpty && !_looksLikeCommand(text)) {
      final entries = <ParsedEntry>[];
      for (final d in _drafts) {
        final amount =
            double.tryParse(d.amount.text.trim().replaceAll(',', ''));
        if (amount == null || amount <= 0) {
          setState(() => _error = 'One amount is missing — fix it, then save.');
          return;
        }
        entries.add(ParsedEntry(
          kind: d.source.kind,
          amount: amount,
          categoryId: d.categoryId,
          note: d.note.text.trim().isEmpty
              ? store.categoryById(d.categoryId).label
              : d.note.text.trim(),
          date: d.date,
          person: d.source.person,
          direction: d.source.direction,
        ));
      }
      final created = await store.addEntries(entries);
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      final parts = <String>[
        for (final e in created.expenses) '${e.note} · ${taka(e.amount)}',
        for (final d in created.debts)
          d.direction == DebtDirection.owedToMe
              ? '${d.person} owes you ${taka(d.amount)}'
              : 'You owe ${d.person} ${taka(d.amount)}',
      ];
      Navigator.of(context).pop('Saved: ${parts.join('  ·  ')}');
      return;
    }

    // A command / question / anything the local parser missed:
    // AI understands and acts.
    setState(() {
      _busy = true;
      _error = null;
      _reply = null;
      _status = 'Thinking…';
    });
    AiCommandResult result;
    try {
      result = store.groqApiKey.trim().isNotEmpty
          ? await interpretCommand(_groq(), store, text)
          : interpretLocalCommand(store, text);
    } catch (_) {
      result = interpretLocalCommand(store, text);
    }
    if (!mounted) return;
    setState(() => _busy = false);

    final reply = result.reply;
    final error = result.error;
    final hasReply = reply != null && reply.trim().isNotEmpty;

    if (result.actions.isEmpty) {
      if (hasReply) {
        HapticFeedback.selectionClick();
        setState(() {
          _reply = reply.trim();
          _status = 'Here you go';
        });
        return;
      }
      // Last resort: local entries, reviewed on this screen.
      _draftTouched = false;
      _syncDrafts();
      setState(() {
        _status = _drafts.isNotEmpty
            ? 'Review, then save.'
            : 'I did not catch that. Edit the words or retry.';
        _error = error != null && error.trim().isNotEmpty
            ? error.trim()
            : null;
      });
      return;
    }

    if (result.needsConfirm || result.actions.any((a) => a.destructive)) {
      final ok = await _confirmActions(result.actions);
      if (!mounted) return;
      if (!ok) {
        setState(() => _status = 'Paused. Review, then save.');
        return;
      }
    }

    setState(() {
      _busy = true;
      _status = 'Doing it…';
    });
    String message;
    try {
      message = await executeAiActions(store, result.actions);
    } catch (_) {
      message = 'That did not work. Try saying it another way.';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    HapticFeedback.mediumImpact();
    if (hasReply && reply.trim().length > 90) {
      setState(() {
        _reply = reply.trim();
        _status = 'Done';
      });
      return;
    }
    final combined = [
      if (message.trim().isNotEmpty) message.trim(),
      if (hasReply) reply.trim(),
    ].join('\n');
    Navigator.of(context).pop(combined.isEmpty ? 'Done' : combined);
  }

  @override
  void dispose() {
    _pulse.dispose();
    _text.dispose();
    for (final d in _drafts) {
      d.dispose();
    }
    _ampSub?.cancel();
    _recorder.dispose();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final energy = ((_level + 2) / 12).clamp(0.0, 1.0).toDouble();
    final text = _text.text.trim();
    final hasText = text.isNotEmpty;
    final isCommand = _looksLikeCommand(text);

    return Scaffold(
      // Bottom controls dock above the keyboard via viewInsets.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(K.s16, K.s8, K.s24, 0),
              child: Row(
                children: [
                  PressScale(
                    onTap: () => Navigator.of(context).pop(),
                    child: const SizedBox(
                      width: 48,
                      height: 48,
                      child: SaluIcon(SaluIconKind.close),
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
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(K.s24, K.s8, K.s24, K.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Waveform orb — rings breathe, bars ride your voice.
                    Center(
                      child: AnimatedBuilder(
                        animation: _pulse,
                        builder: (context, _) {
                          final t = _pulse.value;
                          return SizedBox(
                            height: 176,
                            width: double.infinity,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                for (var ring = 0; ring < 3; ring++)
                                  Opacity(
                                    opacity: _listening
                                        ? (0.20 - ring * 0.055) *
                                            (1 - ((t + ring / 3) % 1))
                                        : 0,
                                    child: Container(
                                      width: 96 +
                                          84 * ((t + ring / 3) % 1) +
                                          18 * energy,
                                      height: 96 +
                                          84 * ((t + ring / 3) % 1) +
                                          18 * energy,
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
                                    for (var i = 0; i < 27; i++) ...[
                                      if (i > 0) const SizedBox(width: 4),
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 110),
                                        curve: K.ease,
                                        width: 4.5,
                                        height: _listening
                                            ? 12 +
                                                92 *
                                                    (0.14 + energy) *
                                                    (0.30 +
                                                        0.70 *
                                                            math
                                                                .sin(i * 0.55 +
                                                                    t *
                                                                        math.pi *
                                                                        2)
                                                                .abs()) *
                                                    (1 -
                                                        0.45 *
                                                            ((i - 13).abs() /
                                                                13))
                                            : 12 +
                                                10 *
                                                    math
                                                        .sin(i * 0.55)
                                                        .abs(),
                                        decoration: BoxDecoration(
                                          color: _listening
                                              ? ink.primary.withValues(
                                                  alpha: 0.45 +
                                                      0.55 *
                                                          (1 -
                                                              (i - 13).abs() /
                                                                  13))
                                              : ink.surface2,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                AnimatedScale(
                                  scale: _listening ? 1 + 0.10 * energy : 1,
                                  duration: K.fast,
                                  curve: K.ease,
                                  child: AnimatedContainer(
                                    duration: K.med,
                                    curve: K.ease,
                                    width: 72,
                                    height: 72,
                                    decoration: BoxDecoration(
                                      color: _listening
                                          ? ink.primary
                                          : ink.surface,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: ink.primary
                                              .withValues(alpha: 0.28),
                                          blurRadius: 22,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: AnimatedSwitcher(
                                      duration: K.fast,
                                      transitionBuilder: (child, anim) =>
                                          ScaleTransition(
                                        scale: anim,
                                        child: FadeTransition(
                                            opacity: anim, child: child),
                                      ),
                                      child: SaluIcon(
                                        _busy
                                            ? SaluIconKind.spark
                                            : SaluIconKind.mic,
                                        key: ValueKey(_busy),
                                        color: _listening
                                            ? ink.onPrimary
                                            : ink.textMuted,
                                        size: 32,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: K.med,
                      switchInCurve: K.ease,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween(
                                  begin: const Offset(0, 0.12),
                                  end: Offset.zero)
                              .animate(anim),
                          child: child,
                        ),
                      ),
                      child: Text(
                        _status,
                        key: ValueKey(_status),
                        style: theme.textTheme.displayLarge
                            ?.copyWith(fontSize: 40),
                      ),
                    ),
                    const SizedBox(height: K.s8),
                    Text(
                      'Speak in Bangla or English. An expense — '
                      '“gari bhara na na, cigarette 60 taka” — or a command: '
                      '“delete last”, “how much on food this month?” '
                      'Nothing saves until you tap Save.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: K.s24),

                    // Editable transcript.
                    AnimatedContainer(
                      duration: K.med,
                      curve: K.ease,
                      padding: const EdgeInsets.symmetric(
                          horizontal: K.s16, vertical: K.s8),
                      decoration: BoxDecoration(
                        color: ink.surface,
                        borderRadius: BorderRadius.circular(K.r28),
                        border: Border.all(
                          color: _listening
                              ? ink.primary.withValues(alpha: 0.45)
                              : Colors.transparent,
                          width: 1.4,
                        ),
                      ),
                      child: TextField(
                        controller: _text,
                        maxLines: 4,
                        minLines: 1,
                        textInputAction: TextInputAction.done,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontSize: 18, height: 1.4),
                        decoration: const InputDecoration(
                          hintText: 'Your words will appear here…',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                        onChanged: (_) {
                          _draftTouched = false;
                          _reply = null;
                          _error = null;
                          _syncDrafts();
                          setState(() {});
                        },
                      ),
                    ),

                    // Answer card.
                    AnimatedSize(
                      duration: K.med,
                      curve: K.ease,
                      alignment: Alignment.topCenter,
                      child: _reply == null
                          ? const SizedBox(width: double.infinity)
                          : Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(top: K.s16),
                              padding: const EdgeInsets.all(K.s16),
                              decoration: BoxDecoration(
                                color: Color.alphaBlend(
                                    ink.primary.withValues(alpha: 0.10),
                                    ink.surface),
                                borderRadius: BorderRadius.circular(K.r28),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                        color: ink.primary,
                                        shape: BoxShape.circle),
                                    child: SaluIcon(SaluIconKind.spark,
                                        color: ink.onPrimary, size: 21),
                                  ),
                                  const SizedBox(width: K.s12),
                                  Expanded(
                                    child: Text(
                                      _reply!,
                                      style: theme.textTheme.headlineMedium
                                          ?.copyWith(
                                              fontSize: 20, height: 1.35),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: K.s12),
                      Row(
                        children: [
                          SaluIcon(SaluIconKind.info,
                              size: 18, color: ink.warning),
                          const SizedBox(width: K.s8),
                          Expanded(
                            child: Text(_error!,
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: ink.warning)),
                          ),
                        ],
                      ),
                    ],

                    // Command preview.
                    if (hasText && isCommand) ...[
                      const SizedBox(height: K.s16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(K.s16),
                        decoration: BoxDecoration(
                          color: ink.surface,
                          borderRadius: BorderRadius.circular(K.r28),
                        ),
                        child: Row(
                          children: [
                            SaluIcon(SaluIconKind.spark,
                                color: ink.primary, size: 22),
                            const SizedBox(width: K.s12),
                            Expanded(
                              child: Text(
                                'This reads like a command. Tap '
                                '“Run command” and I will understand and '
                                'act — anything destructive asks first.',
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: ink.text),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Parsed entries — review & fix before save.
                    if (_drafts.isNotEmpty) ...[
                      const SizedBox(height: K.s24),
                      Row(
                        children: [
                          Text(
                            _drafts.length == 1
                                ? 'ONE ENTRY — CHECK IT'
                                : '${_drafts.length} ENTRIES — CHECK THEM',
                            style: theme.textTheme.labelSmall,
                          ),
                          const Spacer(),
                          if (_draftTouched)
                            PressScale(
                              shrink: 0.92,
                              onTap: () {
                                setState(() {
                                  _draftTouched = false;
                                  _syncDrafts();
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: K.s12, vertical: K.s4),
                                decoration: BoxDecoration(
                                  color: ink.surface,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SaluIcon(SaluIconKind.refresh,
                                        size: 14, color: ink.primary),
                                    const SizedBox(width: K.s4),
                                    Text('Re-read words',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: ink.primary,
                                        )),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: K.s12),
                      for (var i = 0; i < _drafts.length; i++) ...[
                        if (i > 0) const SizedBox(height: K.s12),
                        _DraftCard(
                          store: store,
                          draft: _drafts[i],
                          // Always rebuild: a date change after an
                          // earlier edit must repaint the card too.
                          onTouched: () =>
                              setState(() => _draftTouched = true),
                          onCategory: (id) => setState(() {
                            _drafts[i].categoryId = id;
                            _draftTouched = true;
                          }),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),

            // Bottom controls — ride above the keyboard.
            Padding(
              padding: EdgeInsets.fromLTRB(
                K.s24,
                K.s8,
                K.s24,
                K.s16 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: PressScale(
                          onTap: _busy ? null : _retry,
                          child: Container(
                            height: 56,
                            decoration: BoxDecoration(
                              color: ink.surface,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SaluIcon(SaluIconKind.refresh,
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
                        shrink: 0.9,
                        onTap: (_failed && !_ready) || _busy || _transcribing
                            ? null
                            : (_listening
                                ? _stopListening
                                : _startListening),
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
                            child: SaluIcon(
                              _listening
                                  ? SaluIconKind.stop
                                  : SaluIconKind.mic,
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
                    label: _busy
                        ? _status
                        : !hasText
                            ? 'Speak first'
                            : isCommand
                                ? 'Run command'
                                : _drafts.length > 1
                                    ? 'Save ${_drafts.length} entries'
                                    : 'Save expense',
                    icon: isCommand
                        ? SaluIconKind.spark
                        : SaluIconKind.check,
                    busy: _busy,
                    onTap: hasText && !_busy ? _save : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DraftCard extends StatelessWidget {
  final Store store;
  final _Draft draft;
  final VoidCallback onTouched;
  final ValueChanged<String> onCategory;
  const _DraftCard({
    required this.store,
    required this.draft,
    required this.onTouched,
    required this.onCategory,
  });

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Move the draft to [day], keeping its time of day, and mark
  /// it touched so a transcript resync cannot overwrite the date.
  void _setDate(DateTime day) {
    draft.date = DateTime(day.year, day.month, day.day, draft.date.hour,
        draft.date.minute, draft.date.second);
    onTouched();
  }

  Future<void> _pickDate(BuildContext context) async {
    final ink = InkTone.of(context);
    final first = DateTime(2020);
    final last = DateTime.now().add(const Duration(days: 365));
    var initial = draft.date;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      // Warm ink/emerald only — pin the picker roles so no blue leaks.
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: ink.accent,
              onPrimary: ink.onAccent,
              secondary: ink.accent,
              onSecondary: ink.onAccent,
              surface: ink.bg,
              onSurface: ink.text,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) _setDate(picked);
  }

  Widget _quickChip(BuildContext context, String label, DateTime day) {
    final ink = InkTone.of(context);
    final selected = _isSameDay(draft.date, day);
    return PressScale(
      shrink: 0.92,
      onTap: () => _setDate(day),
      child: AnimatedContainer(
        duration: K.fast,
        curve: K.ease,
        padding:
            const EdgeInsets.symmetric(horizontal: K.s12, vertical: K.s8),
        decoration: BoxDecoration(
          color: selected ? ink.primary : ink.bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? ink.primary : ink.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? ink.onPrimary : ink.textMuted,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final cat = store.categoryById(draft.categoryId);
    final isDebt = draft.source.kind == EntryKind.debt;
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    return AnimatedContainer(
      duration: K.med,
      curve: K.ease,
      padding: const EdgeInsets.all(K.s16),
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(K.r28),
        border: Border.all(
            color: cat.ink.withValues(alpha: 0.35), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: K.med,
                curve: K.ease,
                width: 3,
                height: 52,
                decoration: BoxDecoration(
                  color: cat.ink,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: K.s12),
              SizedBox(
                width: 104,
                child: TextField(
                  controller: draft.amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => onTouched(),
                  style: theme.textTheme.headlineMedium
                      ?.copyWith(fontSize: 26),
                  decoration: InputDecoration(
                    prefixText: '৳',
                    prefixStyle: theme.textTheme.headlineMedium
                        ?.copyWith(fontSize: 22, color: ink.textMuted),
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: UnderlineInputBorder(
                      borderSide:
                          BorderSide(color: cat.ink, width: 1.6),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: K.s12),
              Expanded(
                child: TextField(
                  controller: draft.note,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => onTouched(),
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontSize: 17),
                  decoration: const InputDecoration(
                    hintText: 'Title',
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
            ],
          ),
          if (isDebt) ...[
            const SizedBox(height: K.s8),
            Text(
              draft.source.direction == DebtDirection.iOwe
                  ? 'Debt — you owe ${draft.source.person ?? 'someone'}'
                  : 'Debt — ${draft.source.person ?? 'someone'} owes you',
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: K.s12),
          PressScale(
            onTap: () => _pickDate(context),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: K.s12, vertical: K.s8),
              decoration: BoxDecoration(
                color: ink.bg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: ink.line),
              ),
              child: Row(
                children: [
                  SaluIcon(SaluIconKind.calendar,
                      size: 18, color: ink.accent),
                  const SizedBox(width: K.s8),
                  Expanded(
                    child: Text(
                      dayLabel(draft.date),
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    'Change',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: ink.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: K.s8),
          Row(
            children: [
              _quickChip(context, 'Today', now),
              const SizedBox(width: K.s8),
              _quickChip(context, 'Yesterday', yesterday),
            ],
          ),
          if (!isDebt) ...[
            const SizedBox(height: K.s12),
            Text('CATEGORY — TAP TO CHANGE',
                style: theme.textTheme.labelSmall),
            const SizedBox(height: K.s8),
            CategoryPicker(
              store: store,
              selectedId: draft.categoryId,
              onChanged: onCategory,
            ),
          ],
        ],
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
