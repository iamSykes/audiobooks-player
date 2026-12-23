import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../../core/db/database.dart';
import '../../core/session.dart';

/// Up to three hues of a cover, as (hue in degrees, chroma). Lightness is set
/// when painting, dark enough for white text on any cover.
typedef CoverHues = List<(double, double)>;

/// For books without a cover.
const CoverHues slateHues = [(255, 0.03), (240, 0.04), (270, 0.02)];

const _maxChroma = 0.12, _apart = 25.0;

double _linear(int byte) {
  final c = byte / 255;
  return c <= 0.04045
      ? c / 12.92
      : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

double _cubeRoot(double v) => math.pow(v, 1 / 3).toDouble();

/// Finds the main colors in RGBA pixels, by grouping them in OKLCH.
CoverHues findHues(Uint8List rgba) {
  const bins = 36;
  final weight = List.filled(bins, 0.0);
  final x = List.filled(bins, 0.0), y = List.filled(bins, 0.0);
  final chroma = List.filled(bins, 0.0);
  var pixels = 0;
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    if (rgba[i + 3] < 128) continue;
    pixels++;
    final r = _linear(rgba[i]);
    final g = _linear(rgba[i + 1]);
    final b = _linear(rgba[i + 2]);
    final l = _cubeRoot(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    final m = _cubeRoot(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    final s = _cubeRoot(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    final ok1 = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s;
    final ok2 = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s;
    final c = math.sqrt(ok1 * ok1 + ok2 * ok2);
    if (c < 0.02) continue; // Grey has no hue.
    final hue = (math.atan2(ok2, ok1) * 180 / math.pi + 360) % 360;
    final bin = (hue / 360 * bins).floor() % bins;
    weight[bin] += c;
    x[bin] += ok1;
    y[bin] += ok2;
    chroma[bin] += c * c;
  }
  final order = List.generate(bins, (i) => i)
    ..sort((a, b) => weight[b].compareTo(weight[a]));
  final found = <(double, double)>[];
  for (final bin in order) {
    // A few stray pixels do not make a color.
    if (weight[bin] < pixels * 0.002 || found.length == 3) break;
    final hue = (math.atan2(y[bin], x[bin]) * 180 / math.pi + 360) % 360;
    if (found.any((f) {
      final d = (f.$1 - hue).abs();
      return math.min(d, 360 - d) < _apart;
    })) {
      continue;
    }
    found.add((hue, math.min(chroma[bin] / weight[bin], _maxChroma)));
  }
  return found.isEmpty ? const [(0, 0)] : found;
}

/// An OKLCH color on screen.
ui.Color oklch(double lightness, double chroma, double hue) {
  final h = hue * math.pi / 180;
  final a = chroma * math.cos(h), b = chroma * math.sin(h);
  double cube(double v) => v * v * v;
  final l = cube(lightness + 0.3963377774 * a + 0.2158037573 * b);
  final m = cube(lightness - 0.1055613458 * a - 0.0638541728 * b);
  final s = cube(lightness - 0.0894841775 * a - 1.2914855480 * b);
  int byte(double v) {
    final c = v <= 0.0031308
        ? 12.92 * math.max(v, 0)
        : 1.055 * math.pow(v, 1 / 2.4) - 0.055;
    return (c.clamp(0, 1) * 255).round();
  }

  return ui.Color.fromARGB(
    255,
    byte(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
    byte(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
    byte(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s),
  );
}

/// The colors for a book, worked out once per cover and then remembered.
Future<CoverHues> huesFor(Session session, ItemRow item) async {
  if (!item.hasCover) return slateHues;
  if (item.coverPalette case final saved?) return _decode(saved);
  final file = await session.covers.get(item.id, item.updatedAt);
  if (file == null) return slateHues;
  final hues = await _fromFile(file);
  if (hues == null) return slateHues;
  try {
    await (session.db.update(session.db.item)
          ..where((i) => i.id.equals(item.id)))
        .write(ItemCompanion(coverPalette: Value(_encode(hues))));
  } catch (_) {} // Signed out meanwhile.
  return hues;
}

Future<CoverHues?> _fromFile(File file) async {
  try {
    final codec = await ui.instantiateImageCodec(
      await file.readAsBytes(),
      targetWidth: 64,
      targetHeight: 64,
    );
    final image = (await codec.getNextFrame()).image;
    final pixels = await image.toByteData();
    image.dispose();
    codec.dispose();
    return pixels == null
        ? null
        : await compute(findHues, pixels.buffer.asUint8List());
  } on Exception catch (_) {
    return null; // Not an image after all.
  }
}

String _encode(CoverHues hues) => jsonEncode([
  for (final (h, c) in hues) [h.round(), (c * 1000).round() / 1000],
]);

CoverHues _decode(String text) {
  try {
    return [
      for (final e in (jsonDecode(text) as List).cast<List<dynamic>>())
        ((e[0] as num).toDouble(), (e[1] as num).toDouble()),
    ];
  } catch (_) {
    return slateHues;
  }
}
