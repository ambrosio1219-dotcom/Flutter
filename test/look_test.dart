import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/char_art.dart';
import 'package:dev_life/game/economy.dart';
import 'package:dev_life/game/people.dart';
import 'package:dev_life/model/look.dart';
import 'package:dev_life/model/progress.dart';

void main() {
  test('겉모습 저장과 옛 저장 파일', () {
    final l = Look.forGender('f')
      ..skin = 3
      ..hairColor = 4
      ..trait = 'owl';
    final back = Look.fromJson(jsonDecode(jsonEncode(l.toJson())));
    expect(back, l);
    final p = Progress()..look = l;
    expect(Progress.decode(p.encode()).look, l);
    // 옛 저장 파일은 기본 모습, 특성 없음
    final old = Progress.decode('{"day":5}');
    expect(old.look, Look.standard);
    expect(old.trait, '');
    // 이상한 값은 기본값으로
    final bad = Look.fromJson({'hair': 'mohawk', 'skin': 99, 'trait': 'x'});
    expect(bad.hair, 'short');
    expect(bad.skin, skinTones.length - 1);
    expect(bad.trait, '');
  });

  test('특성이 게임 수치에 영향을 준다', () {
    Progress with_(String t) => Progress()..look = (Look()..trait = t);
    // 강철 멘탈: 잃는 멘탈 절반
    final steel = with_('steel')..changeMental(-10);
    final plain = Progress()..changeMental(-10);
    expect(70 - steel.mental, 5);
    expect(70 - plain.mental, 10);
    // 사교적: 1.5배 빨리 친해진다
    final social = with_('social');
    meet(social, 'junho');
    addBond(social, 'junho', 4);
    expect(bondOf(social, 'junho'), 16);
    // 몰입형: 공부 컨디션 소모 절반
    expect(studyDrain(with_('focus')), 3);
    expect(studyDrain(Progress()), 6);
    // 야무진 손: 외주 보상 +15%
    expect(jobBonus(with_('handy')), closeTo(1.15, .001));
    // 아침형·올빼미: 시간대 보너스와 밤샘
    expect(traitStudyBonus(with_('morning'), 9 * 60), 1);
    expect(traitStudyBonus(with_('morning'), 22 * 60), 0);
    expect(traitStudyBonus(with_('owl'), 22 * 60), 1);
    final owl = with_('owl')..allNightTonight = true;
    final early = with_('morning')..allNightTonight = true;
    owl.newDay(slept: false);
    early.newDay(slept: false);
    expect(owl.mental, greaterThan(early.mental));
  });

  testWidgets('부위 그림을 고른 색으로 칠하고 겹친다', (tester) async {
    final meta = jsonDecode(File('assets/art/char_parts.json').readAsStringSync()) as Map<String, dynamic>;
    final bytes = File('assets/art/char_parts.png').readAsBytesSync();
    late CharParts parts;
    await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(bytes);
      final img = (await codec.getNextFrame()).image;
      final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      parts = CharParts.fromMeta(Uint8List.fromList(data!.buffer.asUint8List()), img.width, meta);
    });
    expect(parts.frames.keys, containsAll(['idle0', 'walk3', 'back1', 'type0', 'guitar1', 'sleep']));
    for (final h in hairStyles.keys) {
      expect(parts.rows, contains('hair_$h'));
    }
    for (final t in topStyles.keys) {
      expect(parts.rows, contains('top_$t'));
    }
    final keyColors = {
      0xff00a0,
      0xff00b0,
      0xff00c0,
      0x00ffa0,
      0x00ffb0,
      0x00ffc0,
      0xa0ff00,
      0xb0ff00,
      0xc0ff00,
      0xd0ff00,
    };
    for (final look in [
      Look(),
      Look.forGender('f')..topColor = 5,
      Look()
        ..hair = 'long'
        ..bottom = 'shorts',
    ]) {
      final px = parts.compose(look);
      expect(px.length, parts.sheetWidth * parts.ch * 4);
      var solid = 0;
      for (var i = 0; i < px.length; i += 4) {
        if (px[i + 3] == 0) continue;
        solid++;
        final rgb = (px[i] << 16) | (px[i + 1] << 8) | px[i + 2];
        expect(keyColors.contains(rgb), isFalse, reason: '열쇠 색이 남아 있어요');
      }
      expect(solid, greaterThan(5000));
    }
    // 고른 상의 색이 실제로 칠해진다
    final red = parts.compose(Look()..topColor = 2);
    final c = clothColors[2].$2 & 0xffffff;
    var found = false;
    for (var i = 0; i < red.length; i += 4) {
      if (((red[i] << 16) | (red[i + 1] << 8) | red[i + 2]) == c) found = true;
    }
    expect(found, isTrue);
  });
}
