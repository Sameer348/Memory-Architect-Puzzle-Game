// Synthesises every sound and the music loop from pure maths (no samples),
// so all audio is original. Run from the project root:
//   dart run tool/generate_audio.dart
//   afconvert -f m4af -d aac -b 64000 assets/audio/music.wav assets/audio/music.m4a
//   rm assets/audio/music.wav
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const sr = 44100;
final rng = Random(3);

void main() {
  Directory('assets/audio').createSync(recursive: true);
  _write('click', _click(), level: 0.4);
  _write('place', _place(), level: 0.6);
  _write('rotate', _rotate(), level: 0.45);
  _write('paint', _paint(), level: 0.45);
  _write('remove', _remove(), level: 0.45);
  _write('tick', _tick(), level: 0.4);
  _write('whoosh', _whoosh(), level: 0.45);
  _write('star', _star(), level: 0.6);
  _write('coin', _coin(), level: 0.5);
  _write('complete', _complete(), level: 0.8);
  _write('fail', _fail(), level: 0.55);
  _write('music', _music(), rate: 22050, level: 0.6);
  stdout.writeln('Audio written to assets/audio/');
}

Float64List _buf(double s, [int rate = sr]) => Float64List((s * rate).round());

Iterable<double> _noise(int n, double k) sync* {
  var lp = 0.0;
  for (var i = 0; i < n; i++) {
    lp += ((rng.nextDouble() * 2 - 1) - lp) * k;
    yield lp;
  }
}

/// Music-box bell: a few inharmonic partials with fast decay.
void _bell(Float64List o, double start, double f, double amp, double decay, [int rate = sr]) {
  const parts = [1.0, 2.0, 3.01, 4.17];
  const amps = [1.0, 0.3, 0.1, 0.05];
  final s0 = (start * rate).round();
  final n = min(o.length - s0, (decay * 6 * rate).round());
  for (var i = 0; i < n; i++) {
    final t = i / rate;
    var v = 0.0;
    for (var p = 0; p < parts.length; p++) {
      v += amps[p] * sin(2 * pi * f * parts[p] * t) * exp(-t / (decay / (1 + p * 0.7)));
    }
    o[s0 + i] += amp * v * min(1.0, t / 0.002);
  }
}

Float64List _click() {
  final o = _buf(0.06);
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    o[i] = sin(2 * pi * 1320 * t) * exp(-t / 0.008);
  }
  return o;
}

/// Wooden "tok" with a soft bell on top.
Float64List _place() {
  final o = _buf(0.35);
  final nz = _noise(o.length, 0.2).toList();
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    o[i] = 0.8 * sin(2 * pi * (420 - 600 * t) * t) * exp(-t / 0.03) + 0.4 * nz[i] * exp(-t / 0.006);
  }
  _bell(o, 0.01, 1046.5, 0.25, 0.08);
  return o;
}

Float64List _rotate() {
  final o = _buf(0.18);
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    o[i] = sin(2 * pi * (500 + 900 * t / 0.18) * t) * sin(pi * t / 0.18);
  }
  return o;
}

Float64List _paint() {
  final o = _buf(0.3);
  final nz = _noise(o.length, 0.06).toList();
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    o[i] = nz[i] * sin(pi * t / 0.3) * 2;
  }
  _bell(o, 0.05, 1568, 0.25, 0.06);
  return o;
}

Float64List _remove() {
  final o = _buf(0.22);
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    o[i] = sin(2 * pi * (700 - 1600 * t) * t) * exp(-t / 0.06);
  }
  return o;
}

Float64List _tick() {
  final o = _buf(0.12);
  _bell(o, 0, 1760, 1, 0.03);
  return o;
}

Float64List _whoosh() {
  final o = _buf(0.5);
  final nz = _noise(o.length, 0.04).toList();
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    o[i] = nz[i] * pow(sin(pi * t / 0.5), 2) * 3;
  }
  return o;
}

Float64List _star() {
  final o = _buf(0.7);
  for (final (k, f) in [1318.5, 1568.0, 2093.0].indexed) {
    _bell(o, k * 0.06, f, 0.6, 0.12);
  }
  return o;
}

Float64List _coin() {
  final o = _buf(0.35);
  _bell(o, 0, 1975.5, 0.6, 0.05);
  _bell(o, 0.07, 2637, 0.7, 0.09);
  return o;
}

/// Rising arpeggio and a held chord.
Float64List _complete() {
  final o = _buf(2.2);
  const notes = [523.25, 659.25, 783.99, 1046.5, 1318.5];
  for (final (k, f) in notes.indexed) {
    _bell(o, k * 0.11, f, 0.7, 0.25);
  }
  for (final f in [523.25, 659.25, 783.99]) {
    _bell(o, 0.65, f, 0.5, 0.5);
  }
  return o;
}

Float64List _fail() {
  final o = _buf(1.0);
  for (final (k, f) in [659.25, 587.33, 493.88].indexed) {
    _bell(o, k * 0.18, f, 0.6, 0.18);
  }
  return o;
}

/// Gentle music-box loop over F – Dm – B♭ – C, 16 bars.
Float64List _music() {
  const rate = 22050, beat = 0.6, bars = 16;
  final o = _buf(bars * 4 * beat, rate);
  void pad(double start, double len, List<double> fs, double amp) {
    final s0 = (start * rate).round();
    for (var i = 0; i < (len * rate).round() && s0 + i < o.length; i++) {
      final t = i / rate;
      final env = min(1.0, t / 0.4) * min(1.0, (len - t) / 0.4);
      var v = 0.0;
      for (final f in fs) {
        v += sin(2 * pi * f * t) + 0.2 * sin(2 * pi * f * 2.003 * t);
      }
      o[s0 + i] += amp * env * v / fs.length;
    }
  }

  const chords = [
    [174.61, 220.0, 261.63],
    [146.83, 174.61, 220.0],
    [116.54, 146.83, 174.61],
    [130.81, 164.81, 196.0],
  ];
  const scale = [698.46, 783.99, 880.0, 1046.5, 1174.66, 1396.91];
  final r = Random(9);
  for (var bar = 0; bar < bars; bar++) {
    final t0 = bar * 4 * beat;
    pad(t0, 4 * beat, chords[bar % 4], 0.12);
    for (var b = 0; b < 8; b++) {
      if (b == 0 || r.nextDouble() < 0.4) {
        _bell(o, t0 + b * beat / 2, scale[r.nextInt(scale.length)], 0.12, 0.35, rate);
      }
    }
  }
  return o;
}

void _write(String name, Float64List data, {int rate = sr, double level = 0.9}) {
  var peak = 0.0;
  for (final v in data) {
    peak = max(peak, v.abs());
  }
  final gain = peak > 0 ? level / peak : 1.0;
  final dataLen = data.length * 2;
  final b = ByteData(44 + dataLen);
  void str(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      b.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  b.setUint32(4, 36 + dataLen, Endian.little);
  str(8, 'WAVEfmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little);
  b.setUint16(22, 1, Endian.little);
  b.setUint32(24, rate, Endian.little);
  b.setUint32(28, rate * 2, Endian.little);
  b.setUint16(32, 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  str(36, 'data');
  b.setUint32(40, dataLen, Endian.little);
  for (var i = 0; i < data.length; i++) {
    b.setInt16(44 + i * 2, (data[i] * gain * 32767).round().clamp(-32768, 32767), Endian.little);
  }
  File('assets/audio/$name.wav').writeAsBytesSync(b.buffer.asUint8List());
}
