import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/player/domain/playable_track.dart';

PlayableTrack trackFrom(String provider, {List<String> artists = const []}) =>
    PlayableTrack(
      catalogId: 1,
      title: 'Cancion',
      provider: provider,
      externalId: 'x',
      artists: artists,
    );

void main() {
  test('each provider is played the way its rules allow', () {
    expect(trackFrom('jamendo').kind, PlaybackKind.directStream);
    expect(trackFrom('internet_archive').kind, PlaybackKind.directStream);
    expect(trackFrom('youtube').kind, PlaybackKind.embeddedPlayer);
    expect(trackFrom('youtube_music').kind, PlaybackKind.externalApp);
    expect(trackFrom('spotify').kind, PlaybackKind.externalApp);
  });

  test('artists are joined with commas for display', () {
    expect(trackFrom('jamendo', artists: ['Ana', 'Beto']).artistLabel, 'Ana, Beto');
    expect(trackFrom('jamendo').artistLabel, '');
  });
}