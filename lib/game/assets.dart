import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// 그림 파일을 읽어 둔다.
class GameArt {
  GameArt(this.room, this.sheet, this.frames, this.guitarGone, this.pov);

  /// 물건 앞에서 캐릭터 눈으로 본 장면 (360 x 720). 물건 id로 찾는다.
  final Map<String, ui.Image> pov;

  static const povIds = ['desk', 'window', 'coffee', 'guitar', 'shelf', 'cat', 'bed', 'radio', 'lamp', 'door', 'plant'];
  final ui.Image room;

  /// 기타를 들고 있을 때 벽 거치대에서 기타를 지운 조각 (206,192 위치).
  final ui.Image guitarGone;
  final ui.Image sheet;
  final Map<String, ui.Rect> frames;

  static GameArt? _cache;

  static Future<GameArt> load([AssetBundle? bundle]) async {
    if (_cache != null) return _cache!;
    final b = bundle ?? rootBundle;
    Future<ui.Image> img(String path) async {
      final data = await b.load(path);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      return (await codec.getNextFrame()).image;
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
    return _cache = GameArt(room, sheet, frames, guitarGone, pov);
  }
}
