import 'package:filmbuster/core/logging/log_buffer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps only the most recent lines once full', () {
    final buffer = LogBuffer(capacity: 3);

    for (var i = 1; i <= 5; i++) {
      buffer.add('line $i');
    }

    expect(buffer.export(), 'line 3\nline 4\nline 5');
  });

  test('exports nothing before the first line', () {
    expect(LogBuffer(capacity: 3).export(), isEmpty);
  });

  test('cuts a line longer than the entry limit', () {
    final buffer = LogBuffer(capacity: 3);

    buffer.add('x' * (LogBuffer.maxEntryLength + 50));

    final entry = buffer.export();
    expect(entry, hasLength(LogBuffer.maxEntryLength + 1));
    expect(entry, endsWith('x…'));
  });
}
