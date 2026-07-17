// Sentezlenmiş ses varlıkları üretir (16-bit PCM WAV).
// Çalıştır: dart run tool/gen_audio.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const sampleRate = 44100;

/// Harf kimlikleri — LetterDatabase ile aynı sıra (+ Ra varyantları).
const letterIds = [
  'elif',
  'be',
  'te',
  'se',
  'cim',
  'ha',
  'hi',
  'dal',
  'zel',
  'ra',
  'ra_ince',
  'ra_kalin',
  'ze',
  'sin',
  'shin',
  'sad',
  'dad',
  'ti',
  'zi',
  'ayn',
  'gayn',
  'fe',
  'kaf',
  'kef',
  'lam',
  'mim',
  'nun',
  'he',
  'vav',
  'ye',
];

void main() {
  final root = Directory.current.path;
  final audioDir = '$root/assets/audio';
  Directory('$audioDir/sfx').createSync(recursive: true);
  Directory('$audioDir/letters').createSync(recursive: true);

  // ── Fon müziği: yumuşak pentatonik pad, 8 sn loop ──
  final bg = _mix([
    _pad([131, 165, 196], 8.0, volume: 0.05),
    _sequence(
      [262, 294, 330, 392, 440, 392, 330, 294],
      noteDur: 1.0,
      volume: 0.07,
      soft: true,
    ),
  ]);
  _writeWav('$audioDir/background_loop.wav', bg);

  // ── SFX ──
  _writeWav(
    '$audioDir/sfx/soft_tap.wav',
    _tone(440, 0.09, volume: 0.30, release: 0.7),
  );
  _writeWav(
    '$audioDir/sfx/success.wav',
    _sequence([659, 784, 1047], noteDur: 0.11, volume: 0.35),
  );
  _writeWav(
    '$audioDir/sfx/reward.wav',
    _mix([
      _sequence([523, 659, 784, 1047, 1319], noteDur: 0.12, volume: 0.32),
      _delay(_pad([523, 659, 784], 0.8, volume: 0.10), 0.6),
    ]),
  );
  _writeWav(
    '$audioDir/sfx/surah_snippet.wav',
    _sequence(
      [392, 440, 523, 440, 392, 330],
      noteDur: 0.42,
      volume: 0.22,
      soft: true,
    ),
  );

  // ── Harf telaffuz proxy'leri: kısa, ayırt edilebilir motifler ──
  for (var i = 0; i < letterIds.length; i++) {
    final id = letterIds[i];
    _writeWav('$audioDir/letters/$id.wav', _letterMotif(i, id));
  }

  stdout.writeln('WAV dosyaları üretildi: $audioDir');
  stdout.writeln('  harf: ${letterIds.length} dosya');
}

/// Her harf için benzersiz kısa motif (frekans + ritim imzası).
List<double> _letterMotif(int index, String id) {
  final base = 220.0 + (index % 12) * 35.0 + (index ~/ 12) * 18.0;
  final pattern = index % 5;
  late List<double> samples;
  switch (pattern) {
    case 0:
      samples = _sequence(
        [base, base * 1.25, base],
        noteDur: 0.16,
        volume: 0.38,
      );
    case 1:
      samples = _mix([
        _tone(base, 0.42, volume: 0.36, soft: true),
        _delay(_tone(base * 1.5, 0.18, volume: 0.22), 0.12),
      ]);
    case 2:
      samples = _sequence(
        [base * 0.75, base, base * 1.33],
        noteDur: 0.14,
        volume: 0.36,
      );
    case 3:
      samples = _tone(base, 0.55, volume: 0.34, attack: 0.04, release: 0.45);
    default:
      samples = _sequence(
        [base, base * 0.85, base * 1.15, base],
        noteDur: 0.11,
        volume: 0.35,
        soft: true,
      );
  }
  // Ra varyantları biraz farklı timbre.
  if (id == 'ra_ince') {
    samples = _sequence([base * 1.2, base * 1.45], noteDur: 0.2, volume: 0.36);
  } else if (id == 'ra_kalin') {
    samples = _sequence(
      [base * 0.7, base * 0.85],
      noteDur: 0.22,
      volume: 0.38,
      soft: true,
    );
  }
  return samples;
}

List<double> _tone(
  double freq,
  double dur, {
  double volume = 0.3,
  double attack = 0.08,
  double release = 0.35,
  bool soft = false,
}) {
  final n = (dur * sampleRate).round();
  final out = List<double>.filled(n, 0);
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    final progress = i / n;
    double env;
    if (progress < attack) {
      env = progress / attack;
    } else if (progress > 1 - release) {
      env = (1 - progress) / release;
    } else {
      env = 1;
    }
    var s = sin(2 * pi * freq * t);
    s += (soft ? 0.15 : 0.30) * sin(2 * pi * freq * 2 * t);
    if (!soft) s += 0.10 * sin(2 * pi * freq * 3 * t);
    out[i] = s * env * volume;
  }
  return out;
}

List<double> _sequence(
  List<double> freqs, {
  required double noteDur,
  double volume = 0.3,
  bool soft = false,
}) {
  final out = <double>[];
  for (final f in freqs) {
    out.addAll(_tone(f, noteDur, volume: volume, soft: soft));
  }
  return out;
}

List<double> _pad(List<double> freqs, double dur, {double volume = 0.08}) {
  final n = (dur * sampleRate).round();
  final out = List<double>.filled(n, 0);
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    final progress = i / n;
    final env = min(1.0, min(progress / 0.1, (1 - progress) / 0.1));
    var s = 0.0;
    for (final f in freqs) {
      s += sin(2 * pi * f * t) + 0.2 * sin(2 * pi * f * 1.005 * t);
    }
    out[i] = s / freqs.length * env * volume;
  }
  return out;
}

List<double> _delay(List<double> samples, double seconds) {
  return [
    ...List<double>.filled((seconds * sampleRate).round(), 0),
    ...samples,
  ];
}

List<double> _mix(List<List<double>> tracks) {
  final n = tracks.map((t) => t.length).reduce(max);
  final out = List<double>.filled(n, 0);
  for (final t in tracks) {
    for (var i = 0; i < t.length; i++) {
      out[i] += t[i];
    }
  }
  final peak = out.fold<double>(0, (p, s) => max(p, s.abs()));
  if (peak > 0.95) {
    for (var i = 0; i < out.length; i++) {
      out[i] = out[i] / peak * 0.95;
    }
  }
  return out;
}

void _writeWav(String path, List<double> samples) {
  final dataSize = samples.length * 2;
  final bytes = ByteData(44 + dataSize);
  void str(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      bytes.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  bytes.setUint32(4, 36 + dataSize, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 1, Endian.little);
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  str(36, 'data');
  bytes.setUint32(40, dataSize, Endian.little);

  for (var i = 0; i < samples.length; i++) {
    final v = (samples[i].clamp(-1.0, 1.0) * 32767).round();
    bytes.setInt16(44 + i * 2, v, Endian.little);
  }

  File(path).writeAsBytesSync(bytes.buffer.asUint8List());
  stdout.writeln(
    '  yazıldı: $path (${(samples.length / sampleRate).toStringAsFixed(1)}s)',
  );
}
