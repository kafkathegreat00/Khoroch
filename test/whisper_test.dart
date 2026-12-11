// ignore_for_file: type=lint, deprecated_member_use
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/services/groq.dart';
import 'package:khoroch/services/parser.dart';
import 'package:khoroch/services/voice_transcribe.dart';

void main() {
  group('Groq Whisper request', () {
    late Directory tmp;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('khoroch-whisper');
      await File('${tmp.path}/voice.m4a').writeAsBytes([0, 1, 2, 3]);
    });

    tearDown(() async {
      await tmp.delete(recursive: true);
    });

    test('primary model is whisper-large-v3-turbo, fallback is large-v3',
        () {
      expect(GroqService.primaryWhisperModel, 'whisper-large-v3-turbo');
      expect(GroqService.whisperModels,
          ['whisper-large-v3-turbo', 'whisper-large-v3']);
    });

    test('multipart request targets Groq audio endpoint in Bangla', () {
      final request = GroqService.buildWhisperRequest(
        filePath: '${tmp.path}/voice.m4a',
        model: 'whisper-large-v3-turbo',
        apiKey: 'gsk_test key',
      );
      expect(request.url.toString(),
          'https://api.groq.com/openai/v1/audio/transcriptions');
      expect(request.method, 'POST');
      expect(request.fields['model'], 'whisper-large-v3-turbo');
      expect(request.fields['language'], 'bn');
      expect(request.fields['response_format'], 'json');
      expect(request.fields['prompt'], isNotNull);
      expect(request.fields['prompt']!, contains('taka'));
      expect(request.fields['prompt']!, contains('ancholik'));
      // Key artefacts (spaces/quotes) are cleaned, never sent raw.
      expect(request.headers['Authorization'], 'Bearer gsk_testkey');
      expect(request.files.length, 1);
      expect(request.files.first.field, 'file');
      expect(request.files.first.filename, 'voice.m4a');
    });

    test('fallback model builds the same request shape', () {
      final request = GroqService.buildWhisperRequest(
        filePath: '${tmp.path}/voice.m4a',
        model: 'whisper-large-v3',
        apiKey: 'gsk_abc',
      );
      expect(request.fields['model'], 'whisper-large-v3');
      expect(request.fields['language'], 'bn');
    });

    test('transcribeAudio without a key fails clearly, no network call',
        () async {
      final service = GroqService('');
      final result =
          await service.transcribeAudio('${tmp.path}/voice.m4a');
      expect(result.text, isNull);
      expect(result.error, contains('No Groq key'));
    });

    test('transcribeAudio with a missing file fails clearly', () async {
      final service = GroqService('gsk_test');
      final result =
          await service.transcribeAudio('${tmp.path}/nope.m4a');
      expect(result.text, isNull);
      expect(result.error, contains('No recording'));
    });
  });

  group('regional Bangla dialect', () {
    test('normalizeDialect maps ancholik words to standard forms', () {
      expect(normalizeDialect('teka'), 'taka');
      expect(normalizeDialect('khaisi'), 'khawa');
      expect(normalizeDialect('korci'), 'korlam');
      expect(normalizeDialect('disi'), 'dilam');
      expect(normalizeDialect('bara'), 'bhara');
      expect(normalizeDialect('bazaar'), 'bazar');
    });

    test('dialect expense parses like standard Bangla', () {
      final entries = parseLocallyAll('ajke 120 teka rickshaw bara disi');
      expect(entries.length, 1);
      expect(entries.first.amount, 120);
      expect(entries.first.categoryId, 'transport');
    });

    test('dialect food words parse', () {
      final entries = parseLocallyAll('khaisi 40 teka singara');
      expect(entries.length, 1);
      expect(entries.first.amount, 40);
      expect(entries.first.categoryId, 'food');
    });
  });

  group('voice transcribe guards (v4.2.1 auto-pause fix)', () {
    test('missing recording is an error, never a silent return', () {
      expect(
        recordingProblem(path: null, exists: false, sizeBytes: 0),
        contains('No voice recording was captured'),
      );
      expect(
        recordingProblem(path: '', exists: false, sizeBytes: 0),
        contains('No voice recording was captured'),
      );
      expect(
        recordingProblem(
            path: '/tmp/nope.m4a', exists: false, sizeBytes: 0),
        contains('No voice recording was captured'),
      );
    });

    test('empty recording file is an error', () {
      expect(
        recordingProblem(
            path: '/tmp/voice.m4a', exists: true, sizeBytes: 0),
        contains('empty'),
      );
    });

    test('a real recording file has no problem', () {
      expect(
        recordingProblem(
            path: '/tmp/voice.m4a', exists: true, sizeBytes: 1234),
        isNull,
      );
    });

    test('auto-pause transcribes a real listening session', () {
      expect(
        shouldTranscribeOnAutoPause(
          wasListening: true,
          suppressAutoTranscribe: false,
          alreadyTranscribing: false,
          recordingPath: '/tmp/voice.m4a',
        ),
        isTrue,
      );
    });

    test('auto-pause does NOT transcribe after an explicit stop/save/retry',
        () {
      expect(
        shouldTranscribeOnAutoPause(
          wasListening: true,
          suppressAutoTranscribe: true,
          alreadyTranscribing: false,
          recordingPath: '/tmp/voice.m4a',
        ),
        isFalse,
      );
    });

    test('auto-pause does NOT transcribe without a session or recording',
        () {
      expect(
        shouldTranscribeOnAutoPause(
          wasListening: false,
          suppressAutoTranscribe: false,
          alreadyTranscribing: false,
          recordingPath: '/tmp/voice.m4a',
        ),
        isFalse,
      );
      expect(
        shouldTranscribeOnAutoPause(
          wasListening: true,
          suppressAutoTranscribe: false,
          alreadyTranscribing: false,
          recordingPath: null,
        ),
        isFalse,
      );
      expect(
        shouldTranscribeOnAutoPause(
          wasListening: true,
          suppressAutoTranscribe: false,
          alreadyTranscribing: true,
          recordingPath: '/tmp/voice.m4a',
        ),
        isFalse,
      );
    });

    test('recorder failing to start is an error, not silent', () {
      expect(
        recorderStartProblem(hasPermission: false, isRecording: false),
        contains('permission'),
      );
      expect(
        recorderStartProblem(hasPermission: true, isRecording: false),
        contains('did not start'),
      );
      expect(
        recorderStartProblem(hasPermission: true, isRecording: true),
        isNull,
      );
    });
  });
}
