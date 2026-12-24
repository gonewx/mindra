import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/features/meditation/domain/services/listening_clock.dart';

void main() {
  late Duration now;
  late ListeningClock clock;
  const s = Duration(seconds: 1);

  setUp(() {
    now = Duration.zero;
    clock = ListeningClock(now: () => now)..start();
  });

  test('正常播放按经过的时间累计', () {
    clock.rebase(s * 10);
    now = s * 5;
    expect(clock.sample(s * 15), s * 5);
    now = s * 8;
    expect(clock.stop(s * 18), s * 3);
    expect(clock.isRunning, isFalse);
    expect(clock.sample(s * 30), Duration.zero);
  });

  test('向前拖动不会多记', () {
    clock.rebase(s * 10);
    now = s * 5;
    expect(clock.sample(s * 590), s * 5);
  });

  test('向后拖动或循环回到开头仍计入', () {
    clock.rebase(s * 58);
    now = s * 5;
    expect(clock.sample(s * 3), s * 5);
  });

  test('位置不动不计时，只前进一部分按前进的计', () {
    clock.rebase(s * 10);
    now = s * 5;
    expect(clock.sample(s * 10), Duration.zero);
    now = s * 10;
    expect(clock.sample(s * 12), s * 2);
  });

  test('长时间没采样：位置能对上就全部计入，对不上最多计 10 秒', () {
    clock.rebase(Duration.zero);
    now = s * 600;
    expect(clock.sample(s * 600), s * 600);
    now = s * 1200;
    expect(clock.sample(null), s * 10);
  });
}
