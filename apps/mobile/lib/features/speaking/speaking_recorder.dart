import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

Future<void> _deleteSpeakingFile(File file) async {
  try {
    await file.delete();
  } on PathNotFoundException {
    // Another session cleanup may already have removed this temporary file.
  }
}

/// Reads, trims/normalizes, and atomically replaces a speaking WAV file.
/// Designed to run inside `Isolate.run` so stopping a recording never stalls UI frames.
Future<void> limitSpeakingWavFile(String path, {int maxSeconds = 30}) async {
  final file = File(path);
  final wav = limitSpeakingWav(
    await file.readAsBytes(),
    maxSeconds: maxSeconds,
  );
  final tempFile = File('$path.tmp');
  try {
    await tempFile.writeAsBytes(wav, flush: true);
    await tempFile.rename(path);
  } catch (_) {
    await _deleteSpeakingFile(tempFile);
    rethrow;
  }
}

/// Keep only complete PCM frames and cap the actual WAV, not just the UI timer.
Uint8List limitSpeakingWav(Uint8List bytes, {int maxSeconds = 30}) {
  if (bytes.length < 44) throw const FormatException('Invalid WAV');
  final input = ByteData.sublistView(bytes);
  String tag(int offset) =>
      String.fromCharCodes(bytes.sublist(offset, offset + 4));
  if (tag(0) != 'RIFF' || tag(8) != 'WAVE') {
    throw const FormatException('Invalid WAV');
  }
  int? start, size;
  bool validFormat = false;
  for (var pos = 12; pos + 8 <= bytes.length;) {
    final length = input.getUint32(pos + 4, Endian.little);
    final end = pos + 8 + length;
    if (end > bytes.length) throw const FormatException('Truncated WAV');
    if (tag(pos) == 'fmt ' && length >= 16) {
      validFormat =
          input.getUint16(pos + 8, Endian.little) == 1 &&
          input.getUint16(pos + 10, Endian.little) == 1 &&
          input.getUint32(pos + 12, Endian.little) == 16000 &&
          input.getUint16(pos + 22, Endian.little) == 16;
    }
    if (tag(pos) == 'data') {
      start = pos + 8;
      size = length;
      break;
    }
    pos = end + (length.isOdd ? 1 : 0);
  }
  if (!validFormat || start == null || size == null || size < 2) {
    throw const FormatException('Expected PCM16 mono 16kHz WAV');
  }
  final length = size.clamp(0, maxSeconds * 16000 * 2) ~/ 2 * 2;
  final out = Uint8List(44 + length);
  final header = ByteData.sublistView(out);
  out.setRange(0, 4, 'RIFF'.codeUnits);
  header.setUint32(4, 36 + length, Endian.little);
  out.setRange(8, 16, 'WAVEfmt '.codeUnits);
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, 1, Endian.little);
  header.setUint32(24, 16000, Endian.little);
  header.setUint32(28, 32000, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  out.setRange(36, 40, 'data'.codeUnits);
  header.setUint32(40, length, Endian.little);
  out.setRange(44, out.length, bytes, start);
  return out;
}

({int byteRate, int dataStart, int dataSize, bool isPcm16Mono})?
_inspectWavHeader(Uint8List bytes) {
  if (bytes.length < 44) return null;
  final input = ByteData.sublistView(bytes);
  String tag(int offset) =>
      String.fromCharCodes(bytes.sublist(offset, offset + 4));
  if (tag(0) != 'RIFF' || tag(8) != 'WAVE') return null;
  int byteRate = 0;
  bool isPcm16Mono = false;
  for (var pos = 12; pos + 8 <= bytes.length;) {
    final length = input.getUint32(pos + 4, Endian.little);
    final end = pos + 8 + length;
    if (tag(pos) == 'fmt ' && length >= 16 && pos + 24 <= bytes.length) {
      final audioFormat = input.getUint16(pos + 8, Endian.little);
      final channels = input.getUint16(pos + 10, Endian.little);
      byteRate = input.getUint32(pos + 16, Endian.little);
      final bitsPerSample = input.getUint16(pos + 22, Endian.little);
      isPcm16Mono = audioFormat == 1 && channels == 1 && bitsPerSample == 16;
    }
    if (tag(pos) == 'data') {
      final available = bytes.length - (pos + 8);
      final dataSize = length <= available ? length : available;
      if (dataSize <= 0) return null;
      return (
        byteRate: byteRate,
        dataStart: pos + 8,
        dataSize: dataSize,
        isPcm16Mono: isPcm16Mono,
      );
    }
    if (end > bytes.length) return null;
    pos = end + (length.isOdd ? 1 : 0);
  }
  return null;
}

/// Computes duration of a PCM WAV byte buffer from its `fmt ` and `data` chunks.
Duration? speakingWavDuration(Uint8List bytes) {
  final info = _inspectWavHeader(bytes);
  if (info == null || info.byteRate <= 0 || info.dataSize <= 0) return null;
  final ms = (info.dataSize * 1000 / info.byteRate).round();
  return Duration(milliseconds: ms);
}

/// Reads WAV duration directly from chunk headers without decoding the full file.
Future<Duration?> readSpeakingWavDuration(String path) async {
  try {
    final file = File(path);
    if (!await file.exists()) return null;
    final raf = await file.open();
    try {
      final fileLen = await raf.length();
      if (fileLen < 44) return null;
      final riff = await raf.read(12);
      if (riff.length < 12) return null;
      if (String.fromCharCodes(riff.sublist(0, 4)) != 'RIFF' ||
          String.fromCharCodes(riff.sublist(8, 12)) != 'WAVE') {
        return null;
      }
      var pos = 12;
      var byteRate = 0;
      while (pos + 8 <= fileLen) {
        await raf.setPosition(pos);
        final chunkHeader = await raf.read(8);
        if (chunkHeader.length < 8) return null;
        final id = String.fromCharCodes(chunkHeader.sublist(0, 4));
        final length = ByteData.sublistView(
          chunkHeader,
        ).getUint32(4, Endian.little);
        if (id == 'fmt ' && length >= 16) {
          final fmt = await raf.read(16);
          if (fmt.length < 16) return null;
          byteRate = ByteData.sublistView(fmt).getUint32(8, Endian.little);
        } else if (id == 'data') {
          if (byteRate <= 0) return null;
          final available = fileLen - (pos + 8);
          final dataSize = length <= available ? length : available;
          if (dataSize <= 0) return null;
          return Duration(milliseconds: (dataSize * 1000 / byteRate).round());
        }
        pos += 8 + length + (length.isOdd ? 1 : 0);
      }
      return null;
    } finally {
      await raf.close();
    }
  } catch (_) {
    return null;
  }
}

/// Returns true if a PCM16 mono WAV has actual AC signal variance above silence.
/// Subtracting the DC mean catches both all-zero silence and emulator stuck-rail
/// DC offsets (e.g. MuMu Player outputting constant +/-32767 frames).
bool speakingWavHasSpeechSignal(Uint8List bytes, {double minAcRms = 10.0}) {
  final info = _inspectWavHeader(bytes);
  if (info == null || !info.isPcm16Mono) return false;
  final sampleCount = info.dataSize ~/ 2;
  if (sampleCount == 0) return false;
  final view = ByteData.sublistView(
    bytes,
    info.dataStart,
    info.dataStart + sampleCount * 2,
  );
  double sum = 0;
  for (var i = 0; i < sampleCount; i++) {
    sum += view.getInt16(i * 2, Endian.little);
  }
  final mean = sum / sampleCount;
  double varianceSum = 0;
  for (var i = 0; i < sampleCount; i++) {
    final diff = view.getInt16(i * 2, Endian.little) - mean;
    varianceSum += diff * diff;
  }
  final acRms = math.sqrt(varianceSum / sampleCount);
  return acRms >= minAcRms;
}

Future<bool> readSpeakingWavHasSpeechSignal(
  String path, {
  double minAcRms = 10.0,
}) async {
  try {
    final file = File(path);
    if (!await file.exists()) return false;
    final bytes = await file.readAsBytes();
    return speakingWavHasSpeechSignal(bytes, minAcRms: minAcRms);
  } catch (_) {
    return false;
  }
}

/// Called once before runApp, when no recorder can be active.
Future<void>? _startupAudioCleanup;

Future<void> prepareSpeakingTemporaryAudio() =>
    _startupAudioCleanup ??= cleanStaleSpeakingAudio().catchError((Object _) {
      // A failed stale-file cleanup should not prevent new recordings.
    });

Future<void> cleanStaleSpeakingAudio({Directory? temporaryDirectory}) async {
  final temporary = temporaryDirectory ?? await getTemporaryDirectory();
  await cleanSharedSpeakingAudio(temporaryDirectory: temporary);
  final owned = Directory('${temporary.path}/lingoroad-speaking');
  if (!await owned.exists()) return;
  await for (final entity in owned.list(recursive: true, followLinks: false)) {
    if (entity is File &&
        (entity.path.endsWith('.wav') ||
            entity.path.endsWith('.wav.tmp') ||
            entity.uri.pathSegments.last.startsWith(
                  'lingoroad-speaking-result-',
                ) &&
                entity.path.endsWith('.json'))) {
      await _deleteSpeakingFile(entity);
    }
  }
}

/// share_plus copies exported WAVs here on Android. Only our named files belong
/// to Speaking, so other features' shared files stay outside this cleanup.
Future<void> cleanSharedSpeakingAudio({Directory? temporaryDirectory}) async {
  final temporary = temporaryDirectory ?? await getTemporaryDirectory();
  final shared = Directory('${temporary.path}/share_plus');
  if (!await shared.exists()) return;
  await for (final file in shared.list(followLinks: false)) {
    final name = file.uri.pathSegments.last;
    if (file is File &&
        name.startsWith('lingoroad-speaking-') &&
        (name.endsWith('.wav') || name.endsWith('.json'))) {
      await _deleteSpeakingFile(file);
    }
  }
}

abstract class SpeakingRecorder {
  Stream<double> get amplitudes;
  Future<bool> hasPermission();
  Future<void> start();
  Future<String?> stop();
  Future<void> clear();
  Future<void> dispose();
}

class DeviceSpeakingRecorder implements SpeakingRecorder {
  DeviceSpeakingRecorder(this.accountId);
  final String accountId;
  int maxSeconds = 30;
  AudioRecorder? _native;
  AudioRecorder get _recorder => _native ??= AudioRecorder();
  @override
  Stream<double> get amplitudes => _recorder
      .onAmplitudeChanged(const Duration(milliseconds: 80))
      .map((amplitude) => amplitude.current);
  Directory? _directory;
  bool _recording = false;
  Future<Directory> _folder() async {
    if (_directory != null) return _directory!;
    await prepareSpeakingTemporaryAudio();
    final root = await getTemporaryDirectory();
    final id = accountId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return _directory = await Directory(
      '${root.path}/lingoroad-speaking/$id',
    ).create(recursive: true);
  }

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();
  @override
  Future<void> start() async {
    await clear();
    final directory = await _folder();
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path:
          '${directory.path}/lingoroad-speaking-${DateTime.now().microsecondsSinceEpoch}.wav',
    );
    _recording = true;
  }

  @override
  Future<String?> stop() async {
    if (!_recording) return null;
    _recording = false;
    final path = await _recorder.stop();
    if (path != null) {
      final max = maxSeconds;
      await Isolate.run(() => limitSpeakingWavFile(path, maxSeconds: max));
    }
    return path;
  }

  @override
  Future<void> clear() async {
    if (_recording) {
      await _recorder.cancel();
      _recording = false;
    }
    final directory = _directory;
    if (directory == null) return;
    await cleanSharedSpeakingAudio();
    await for (final file in directory.list(followLinks: false)) {
      if (file is File &&
          (file.path.endsWith('.wav') ||
              file.path.endsWith('.wav.tmp') ||
              file.uri.pathSegments.last.startsWith(
                    'lingoroad-speaking-result-',
                  ) &&
                  file.path.endsWith('.json'))) {
        await _deleteSpeakingFile(file);
      }
    }
  }

  @override
  Future<void> dispose() async {
    await clear();
    await _native?.dispose();
  }
}
