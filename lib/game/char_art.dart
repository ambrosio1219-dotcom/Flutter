import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../model/look.dart';

/// 부위별로 나눠 그린 주인공 그림 (char_parts.png). 고른 모습대로 색을 바꿔 칠하고 겹친다.
class CharParts {
  CharParts(this.px, this.width, this.cw, this.ch, this.frames, this.rows);

  /// 원본 RGBA 픽셀.
  final Uint8List px;
  final int width;
  final int cw;
  final int ch;

  /// 프레임 이름 → (칸 번호, 너비, 높이).
  final Map<String, (int, int, int)> frames;

  /// 층 이름 → 줄 번호.
  final Map<String, int> rows;

  static CharParts fromMeta(Uint8List px, int width, Map<String, dynamic> meta) {
    final cell = (meta['cell'] as List).cast<num>();
    final frames = <String, (int, int, int)>{};
    (meta['frames'] as Map).forEach((k, v) {
      final l = (v as List).cast<num>();
      frames['$k'] = (l[0].toInt(), l[1].toInt(), l[2].toInt());
    });
    final rows = <String, int>{};
    (meta['rows'] as Map).forEach((k, v) => rows['$k'] = (v as num).toInt());
    return CharParts(px, width, cell[0].toInt(), cell[1].toInt(), frames, rows);
  }

  static const outline = 0xff2a2233;

  // 그림에 쓴 열쇠 색 (tool/art/draw_char_parts.py 와 같아야 한다).
  static const _skinKeys = [0xff00a0, 0xff00b0, 0xff00c0];
  static const _hairKeys = [0x00ffa0, 0x00ffb0, 0x00ffc0];
  static const _topKeys = [0xa0ff00, 0xb0ff00, 0xc0ff00, 0xd0ff00];
  static const _bottomKeys = [0x00a0ff, 0x00b0ff, 0x00c0ff];
  static const _shoeKeys = [0xffa000, 0xffb000];

  static Map<int, int> palette(Look l) {
    final m = <int, int>{};
    void put(List<int> keys, List<int> cols) {
      for (var i = 0; i < keys.length; i++) {
        m[keys[i]] = cols[i];
      }
    }

    put(_skinKeys, skinTones[l.skin].$2);
    put(_hairKeys, ramp(hairColors[l.hairColor].$2, 3));
    put(_topKeys, ramp(clothColors[l.topColor].$2, 4));
    put(_bottomKeys, ramp(bottomColors[l.bottomColor].$2, 3));
    put(_shoeKeys, ramp(shoeColors[l.shoeColor].$2, 2));
    return m;
  }

  /// 겹치는 순서 (아래 → 위).
  static List<String> layers(Look l) => [
    if (l.hair == 'long') 'hairback_long',
    'skin',
    'bottom_${l.bottom}',
    'shoes_${l.shoes}',
    'top_${l.top}',
    'prop',
    'skin2',
    'topf_${l.top}',
    'face_${l.face}',
    'hair_${l.hair}',
  ];

  int get sheetWidth => cw * frames.length;

  /// 모든 프레임을 가로로 늘어놓은 RGBA 픽셀.
  Uint8List compose(Look look) {
    final w = sheetWidth;
    final out = Uint8List(w * ch * 4);
    final pal = palette(look);
    final order = [for (final n in layers(look)) ?rows[n]];
    for (final (col, _, _) in frames.values) {
      for (final row in order) {
        for (var y = 0; y < ch; y++) {
          final src = ((row * ch + y) * width + col * cw) * 4;
          final dst = (y * w + col * cw) * 4;
          for (var x = 0; x < cw; x++) {
            final s = src + x * 4;
            if (px[s + 3] == 0) continue;
            final rgb = (px[s] << 16) | (px[s + 1] << 8) | px[s + 2];
            final to = pal[rgb];
            final d = dst + x * 4;
            if (to != null) {
              out[d] = (to >> 16) & 0xff;
              out[d + 1] = (to >> 8) & 0xff;
              out[d + 2] = to & 0xff;
            } else {
              out[d] = px[s];
              out[d + 1] = px[s + 1];
              out[d + 2] = px[s + 2];
            }
            out[d + 3] = 255;
          }
        }
      }
      // 외곽선
      final solid = List<bool>.generate(cw * ch, (i) => out[((i ~/ cw) * w + col * cw + i % cw) * 4 + 3] > 0);
      for (var y = 0; y < ch; y++) {
        for (var x = 0; x < cw; x++) {
          if (solid[y * cw + x]) continue;
          final near =
              (x > 0 && solid[y * cw + x - 1]) ||
              (x < cw - 1 && solid[y * cw + x + 1]) ||
              (y > 0 && solid[(y - 1) * cw + x]) ||
              (y < ch - 1 && solid[(y + 1) * cw + x]);
          if (!near) continue;
          final d = (y * w + col * cw + x) * 4;
          out[d] = (outline >> 16) & 0xff;
          out[d + 1] = (outline >> 8) & 0xff;
          out[d + 2] = outline & 0xff;
          out[d + 3] = 255;
        }
      }
    }
    return out;
  }

  Map<String, ui.Rect> frameRects() => {
    for (final e in frames.entries)
      e.key: ui.Rect.fromLTWH((e.value.$1 * cw).toDouble(), 0, e.value.$2.toDouble(), e.value.$3.toDouble()),
  };

  Future<ui.Image> composeImage(Look look) {
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(compose(look), sheetWidth, ch, ui.PixelFormat.rgba8888, done.complete);
    return done.future;
  }
}

/// 눈높이 장면 속 손·소매 색을 고른 모습으로 바꾸는 표 (기본 모습이면 비어 있다).
Map<int, int> povSwapFor(Look l) {
  final m = <int, int>{};
  final top = ramp(clothColors[l.topColor].$2, 4);
  if (l.topColor != 0) {
    m[0xa5c4ec] = top[0] & 0xffffff;
    m[0x7ea6d8] = top[1] & 0xffffff;
    m[0x6189bd] = top[2] & 0xffffff;
    m[0x4b6e9c] = top[3] & 0xffffff;
  }
  if (l.skin != 0) {
    final s = skinTones[l.skin].$2;
    m[0xf8e0c8] = s[0] & 0xffffff;
    m[0xf3cfb1] = s[1] & 0xffffff;
    m[0xdfab8b] = s[2] & 0xffffff;
  }
  return m;
}
