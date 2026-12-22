import 'package:filmbuster/presentation/features/player/services/media_kit_playback_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart' as mk;

/// A player that only remembers what it was told to open.
class _SilentPlatform extends mk.PlatformPlayer {
  _SilentPlatform(this._opened)
    : super(configuration: const mk.PlayerConfiguration());

  final List<String> _opened;

  @override
  Future<void> open(mk.Playable playable, {bool play = true}) async =>
      _opened.add((playable as mk.Media).uri);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const film = 'https://example.org/sintel-1080.mp4';
  const otherQuality = 'https://example.org/sintel-720.mp4';
  const position = Duration(minutes: 5);

  late List<String> opened;
  late MediaKitPlaybackEngine engine;

  setUp(() {
    opened = [];
    engine = MediaKitPlaybackEngine(
      createPlayer: () => mk.Player(platformPlayer: _SilentPlatform(opened)),
    )..create();
  });

  tearDown(() => engine.dispose());

  test('a rebuilt player opens the stream it was rebuilt for', () async {
    await engine.recreateAt(film, position);

    expect(opened, [film]);
  });

  test('a stream opened while the player is rebuilt stays open', () async {
    final rebuilt = engine.recreateAt(film, position);
    await engine.open(otherQuality, start: position);
    await rebuilt;

    expect(opened, [otherQuality]);
  });
}
