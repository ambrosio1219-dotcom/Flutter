import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/weather.dart';

void main() {
  test('비는 사흘에 한 번쯤, 몇 시간만 온다', () {
    var rainyDays = 0;
    for (var d = 1; d <= 300; d++) {
      var any = false;
      var minutes = 0;
      for (var m = 0; m < 24 * 60; m += 10) {
        final r = Weather.rainAt(d, m.toDouble());
        expect(r, inInclusiveRange(0, 1));
        if (r > 0) {
          any = true;
          minutes += 10;
        }
      }
      if (any) {
        rainyDays++;
        expect(minutes, lessThanOrEqualTo(400));
      }
    }
    expect(rainyDays, inInclusiveRange(60, 140));
  });

  test('같은 날 같은 시각은 늘 같은 날씨', () {
    expect(Weather.rainAt(7, 600), Weather.rainAt(7, 600));
  });
}
