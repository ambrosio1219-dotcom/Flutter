import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../model/look.dart';
import 'char_art.dart';
import 'hero_painter.dart';

/// 그림 파일을 읽어 둔다.
class GameArt {
  GameArt(this.room, this.sheet, this.frames, this.guitarGone, this.pov, [this.places = const {}, this.parts]);

  /// 부위별 주인공 그림. 고른 모습으로 칠한 시트가 [playerSheet].
  final CharParts? parts;
  ui.Image? playerSheet;

  /// 4배로 부드럽게 키운 그림판 (고화질 그림에서 쓴다).
  ui.Image? playerSheetHd;
  ui.Image? sheetHd;
  Map<String, ui.Rect> playerFrames = const {};
  Look? _look;

  /// 지금 주인공 겉모습.
  Look? get look => _look;

  HeroPainter? _hero;

  /// 고운 픽셀 주인공 화가 (겉모습과 든 기타가 같으면 다시 쓴다).
  HeroPainter? heroFor(int guitarBody) {
    final l = _look;
    if (l == null) return null;
    final h = _hero;
    if (h != null && h.look == l && h.guitarBody == guitarBody) return h;
    return _hero = HeroPainter(l, guitarBody: guitarBody);
  }

  /// 고른 모습으로 바꿔 칠한 눈높이 장면 (손과 소매 색).
  final Map<String, ui.Image> _lookPov = {};

  /// 고른 모습으로 주인공 그림과 눈높이 장면을 다시 칠한다.
  Future<void> applyLook(Look look) async {
    final pp = parts;
    if (pp == null || look == _look) return;
    _look = look.copy();
    playerSheet = await pp.composeImage(look);
    playerSheetHd = await smooth4x(playerSheet!);
    playerFrames = pp.frameRects();
    _lookPov.clear();
    final swap = povSwapFor(look);
    if (swap.isNotEmpty) {
      for (final e in pov.entries) {
        _lookPov[e.key] = await _swap(e.value, swap);
      }
    }
    final had = _levels.keys.toList();
    _levels.clear();
    for (final lv in had) {
      await prepareLevel(lv);
    }
  }

  /// 집 밖 장소 장면 (360 x 720): 카페, 학교, 회사.
  final Map<String, ui.Image> places;
  static const placeIds = ['cafe', 'school', 'office'];

  /// 물건 앞에서 캐릭터 눈으로 본 장면 (360 x 720). 물건 id로 찾는다.
  final Map<String, ui.Image> pov;

  static const povIds = ['desk', 'window', 'coffee', 'guitar', 'shelf', 'cat', 'bed', 'radio', 'lamp', 'door', 'plant'];
  final ui.Image room;

  /// 기타를 들고 있을 때 벽 거치대에서 기타를 지운 조각 (206,192 위치).
  final ui.Image guitarGone;
  final ui.Image sheet;
  final Map<String, ui.Rect> frames;

  static GameArt? _cache;

  /// 방 단계마다 바꿔 칠하는 색 (원래 색 → 새 색).
  static const roomSwaps = <int, Map<int, int>>{
    1: {
      // 차분한 초록 벽지
      0x76657f: 0x6f8574, 0x6a5a73: 0x637867, 0x82718a: 0x7c9281, 0x54455d: 0x4c5e51, 0x3f3346: 0x37463c,
    },
    2: {
      // 크림색 벽과 밝은 원목 마루
      0x76657f: 0x9c8a74, 0x6a5a73: 0x8f7d67, 0x82718a: 0xa99781, 0x54455d: 0x77654f, 0x3f3346: 0x54473a,
      0x94674c: 0xb08156, 0x8c6046: 0xa7774f, 0x875c43: 0xa07249,
    },
  };

  final Map<int, (ui.Image, ui.Image, Map<String, ui.Image>)> _levels = {};

  ui.Image roomAt(int lv) => _levels[lv]?.$1 ?? room;
  ui.Image guitarGoneAt(int lv) => _levels[lv]?.$2 ?? guitarGone;
  ui.Image? povAt(String id, int lv) => _levels[lv]?.$3[id] ?? _lookPov[id] ?? pov[id];

  /// 방 단계 그림을 미리 만들어 둔다 (한 번만).
  Future<void> prepareLevel(int lv) async {
    final map = roomSwaps[lv];
    if (map == null || _levels.containsKey(lv)) return;
    final r = await _swap(room, map);
    final g = await _swap(guitarGone, map);
    final pv = <String, ui.Image>{};
    for (final e in pov.entries) {
      pv[e.key] = await _swap(_lookPov[e.key] ?? e.value, map);
    }
    _levels[lv] = (r, g, pv);
  }

  static Future<ui.Image> _fromPixels(ui.Image src) async {
    final data = await src.toByteData(format: ui.ImageByteFormat.rawRgba);
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      Uint8List.fromList(data!.buffer.asUint8List()),
      src.width,
      src.height,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
  }

  /// 픽셀 그림을 Scale2x 두 번으로 4배 키운다. 계단 같은 대각선이 매끈해진다.
  static Future<ui.Image> smooth4x(ui.Image src) async {
    final data = await src.toByteData(format: ui.ImageByteFormat.rawRgba);
    var w = src.width, h = src.height;
    var px = Uint32List.view(Uint8List.fromList(data!.buffer.asUint8List()).buffer);
    for (var pass = 0; pass < 2; pass++) {
      px = _scale2x(px, w, h);
      w *= 2;
      h *= 2;
    }
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(px.buffer.asUint8List(), w, h, ui.PixelFormat.rgba8888, done.complete);
    return done.future;
  }

  static Uint32List _scale2x(Uint32List a, int w, int h) {
    final ow = w * 2;
    final out = Uint32List(w * h * 4);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        final pp = a[i];
        final up = y > 0 ? a[i - w] : pp;
        final right = x < w - 1 ? a[i + 1] : pp;
        final left = x > 0 ? a[i - 1] : pp;
        final down = y < h - 1 ? a[i + w] : pp;
        final o = 2 * y * ow + 2 * x;
        out[o] = (left == up && left != down && up != right) ? up : pp;
        out[o + 1] = (up == right && up != left && right != down) ? right : pp;
        out[o + ow] = (down == left && down != right && left != up) ? left : pp;
        out[o + ow + 1] = (right == down && right != up && down != left) ? down : pp;
      }
    }
    return out;
  }

  static Future<ui.Image> _swap(ui.Image src, Map<int, int> map) async {
    final data = await src.toByteData(format: ui.ImageByteFormat.rawRgba);
    final px = Uint8List.fromList(data!.buffer.asUint8List());
    for (var i = 0; i < px.length; i += 4) {
      if (px[i + 3] == 0) continue;
      final to = map[(px[i] << 16) | (px[i + 1] << 8) | px[i + 2]];
      if (to == null) continue;
      px[i] = (to >> 16) & 0xff;
      px[i + 1] = (to >> 8) & 0xff;
      px[i + 2] = to & 0xff;
    }
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(px, src.width, src.height, ui.PixelFormat.rgba8888, done.complete);
    return done.future;
  }

  static Future<GameArt> load([AssetBundle? bundle]) async {
    if (_cache != null) return _cache!;
    final b = bundle ?? rootBundle;
    Future<ui.Image> img(String path) async {
      final data = await b.load(path);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final decoded = (await codec.getNextFrame()).image;
      if (!kIsWeb) return decoded;
      // 웹(특히 아이폰 사파리)에서는 브라우저가 디코딩한 그림이 그래픽 메모리에 한 번
      // 올라간 뒤 원본이 버려져서, 그리기 판이 바뀌거나 다시 만들어지면 그림이 사라진다.
      // 픽셀을 꺼내 메모리에 둔 그림으로 바꿔 두면 언제든 다시 올릴 수 있다.
      final raster = await _fromPixels(decoded);
      decoded.dispose();
      return raster;
    }

    final room = await img('assets/art/room.png');
    final sheet = await img('assets/art/sprites.png');
    final guitarGone = await img('assets/art/guitar_gone.png');
    final json = jsonDecode(await b.loadString('assets/art/sprites.json')) as Map<String, dynamic>;
    final frames = <String, ui.Rect>{};
    json.forEach((k, v) {
      final l = (v as List).cast<num>();
      frames[k] = ui.Rect.fromLTWH(l[0].toDouble(), l[1].toDouble(), l[2].toDouble(), l[3].toDouble());
    });
    final pov = <String, ui.Image>{};
    for (final id in povIds) {
      pov[id] = await img('assets/art/pov_$id.png');
    }
    final places = <String, ui.Image>{};
    for (final id in placeIds) {
      places[id] = await img('assets/art/place_$id.png');
    }
    final partsImg = await img('assets/art/char_parts.png');
    final partsPx = await partsImg.toByteData(format: ui.ImageByteFormat.rawRgba);
    final parts = CharParts.fromMeta(
      Uint8List.fromList(partsPx!.buffer.asUint8List()),
      partsImg.width,
      jsonDecode(await b.loadString('assets/art/char_parts.json')) as Map<String, dynamic>,
    );
    final art = GameArt(room, sheet, frames, guitarGone, pov, places, parts);
    art.sheetHd = await smooth4x(sheet);
    await art.applyLook(Look());
    return _cache = art;
  }
}
