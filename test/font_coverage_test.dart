import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// 글꼴 파일의 cmap 표에서 글자 목록을 읽는다 (형식 4, 12).
Set<int> _codepoints(String path) {
  final b = ByteData.sublistView(File(path).readAsBytesSync());
  final n = b.getUint16(4);
  var cmap = -1;
  for (var i = 0; i < n; i++) {
    final rec = 12 + i * 16;
    final tag = String.fromCharCodes([for (var k = 0; k < 4; k++) b.getUint8(rec + k)]);
    if (tag == 'cmap') cmap = b.getUint32(rec + 8);
  }
  expect(cmap, isNot(-1), reason: '$path 에 cmap 이 없음');
  final out = <int>{};
  final count = b.getUint16(cmap + 2);
  for (var i = 0; i < count; i++) {
    final sub = cmap + b.getUint32(cmap + 4 + i * 8 + 4);
    final format = b.getUint16(sub);
    if (format == 12) {
      final groups = b.getUint32(sub + 12);
      for (var g = 0; g < groups; g++) {
        final o = sub + 16 + g * 12;
        for (var c = b.getUint32(o); c <= b.getUint32(o + 4); c++) {
          out.add(c);
        }
      }
    } else if (format == 4) {
      final seg = b.getUint16(sub + 6) ~/ 2;
      for (var s = 0; s < seg; s++) {
        final end = b.getUint16(sub + 14 + s * 2);
        final start = b.getUint16(sub + 16 + seg * 2 + s * 2);
        for (var c = start; c <= end && c != 0xffff; c++) {
          out.add(c);
        }
      }
    }
  }
  return out;
}

void main() {
  test('게임에 나오는 글자가 가볍게 만든 글꼴에 모두 들어 있다', () {
    final used = <int>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (f.path.endsWith('.dart')) used.addAll(f.readAsStringSync().runes);
    }
    used.removeWhere((c) => c < 0x20);
    for (final font in ['Galmuri11', 'Galmuri11-Bold', 'GalmuriMono11']) {
      final have = _codepoints('assets/fonts/$font.ttf');
      // 원본 글꼴에도 없는 글자(예: ✗)는 원래부터 기기 글꼴로 보이므로 빼고 본다.
      final orig = _codepoints('tool/fonts/src/$font.ttf');
      final missing = used.where((c) => orig.contains(c) && !have.contains(c)).map(String.fromCharCode).toList();
      expect(missing, isEmpty, reason: '$font 에 없는 글자: ${missing.join()}  → python3 tool/fonts/subset_fonts.py');
    }
  });

  test('글꼴이 가볍다 (세 개 합쳐 2MB 이하)', () {
    var total = 0;
    for (final font in ['Galmuri11', 'Galmuri11-Bold', 'GalmuriMono11']) {
      total += File('assets/fonts/$font.ttf').lengthSync();
    }
    expect(total, lessThan(2 * 1024 * 1024));
  });
}
