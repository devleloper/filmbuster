import 'dart:collection';

/// The last [capacity] log lines, held in memory only; older lines are
/// dropped as new ones arrive, and a line longer than [maxEntryLength] is cut.
class LogBuffer {
  LogBuffer({required this.capacity}) : assert(capacity > 0);

  static const int maxEntryLength = 4000;

  final int capacity;
  final Queue<String> _lines = ListQueue();

  void add(String line) {
    if (_lines.length == capacity) _lines.removeFirst();
    _lines.addLast(
      line.length > maxEntryLength
          ? '${line.substring(0, maxEntryLength)}…'
          : line,
    );
  }

  /// The lines, oldest first, as plain text.
  String export() => _lines.join('\n');
}
