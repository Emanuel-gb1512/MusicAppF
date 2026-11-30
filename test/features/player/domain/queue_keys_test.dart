import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/player/domain/queue_keys.dart';

void main() {
  test('different ids get different keys', () {
    expect(queueItemKeys(['a', 'b', 'c']), ['a#1', 'b#1', 'c#1']);
  });

  test('the same id repeated still gets unique keys', () {
    final keys = queueItemKeys(['a', 'b', 'a', 'a']);

    expect(keys, ['a#1', 'b#1', 'a#2', 'a#3']);
    expect(keys.toSet().length, keys.length);
  });
}