// ignore_for_file: type=lint
/// Pure, testable guards for the AI Voice flow.
///
/// The v4.2.0 Whisper build had three silent traps that all produced
/// the same user-visible symptom — "I spoke, nothing was written":
///  1. a missing/empty recording was silently ignored,
///  2. the on-device engine auto-pausing (12s silence) never sent
///     the recording to Whisper at all,
///  3. the recorder failing to start was swallowed with no message.
/// These helpers decide each of those cases so the page can always
/// show a clear status instead of going quiet.

/// Human-readable problem with a recording, or null when it is
/// usable for Whisper. [exists] and [sizeBytes] are supplied by
/// the caller so this stays pure and unit-testable.
String? recordingProblem({
  required String? path,
  required bool exists,
  required int sizeBytes,
}) {
  if (path == null || path.isEmpty) {
    return 'No voice recording was captured, so Whisper could not run.';
  }
  if (!exists) {
    return 'No voice recording was captured, so Whisper could not run.';
  }
  if (sizeBytes <= 0) {
    return 'The voice recording came out empty, so Whisper heard nothing.';
  }
  return null;
}

/// Should the auto-pause of the on-device engine (its `done` /
/// `notListening` status, ~12s after the user stops speaking)
/// trigger a Whisper transcription of the recording?
/// True only for a real listening session that actually recorded
/// something and is not already being transcribed — and never when
/// the page itself stopped the engine on purpose (Save / Retry /
/// explicit stop tap), because those paths transcribe (or discard)
/// the recording themselves.
bool shouldTranscribeOnAutoPause({
  required bool wasListening,
  required bool suppressAutoTranscribe,
  required bool alreadyTranscribing,
  required String? recordingPath,
}) {
  if (!wasListening) return false;
  if (suppressAutoTranscribe) return false;
  if (alreadyTranscribing) return false;
  if (recordingPath == null || recordingPath.isEmpty) return false;
  return true;
}

/// Human-readable problem when the recorder could not be started
/// alongside the on-device engine, or null when it is recording.
/// A failed recorder used to fail silently, leaving the user with
/// only the (dialect-deaf) on-device words and no explanation.
String? recorderStartProblem({
  required bool hasPermission,
  required bool isRecording,
}) {
  if (!hasPermission) {
    return 'Microphone permission is off, so voice could not be '
        'recorded for Whisper. Allow the mic and try again.';
  }
  if (!isRecording) {
    return 'Voice recording did not start, so Whisper has nothing '
        'to hear. Tap Retry and speak again.';
  }
  return null;
}
