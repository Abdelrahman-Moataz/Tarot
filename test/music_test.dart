import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarot/music.dart';

class FakeEngine implements MusicEngine {
  int starts = 0;
  int mutes = 0;
  bool? lastMuted;
  String? lastAsset;

  @override
  Future<void> start(String asset) async {
    starts++;
    lastAsset = asset;
  }

  @override
  Future<void> setMuted(bool muted) async {
    mutes++;
    lastMuted = muted;
  }

  @override
  Future<void> dispose() async {}
}

/// The track is 2.6MB of audio. Opening the app must not fetch it: the
/// speaker is the only thing that does, and the app opens silent.
void main() {
  testWidgets('the speaker starts the music once, then mutes and unmutes it', (tester) async {
    final fake = FakeEngine();
    Music.resetForTest(fake);
    addTearDown(() => Music.resetForTest(FakeEngine()));

    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: Center(child: MusicButton())),
      ),
    ));
    expect(fake.starts, 0, reason: 'building the screen must not fetch the track');
    expect(Music.playing.value, isFalse);
    expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);

    await tester.tap(find.byType(MusicButton));
    await tester.pumpAndSettle();
    expect(fake.starts, 1);
    expect(fake.lastAsset, Music.asset);
    expect(Music.playing.value, isTrue);
    expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);

    await tester.tap(find.byType(MusicButton));
    await tester.pumpAndSettle();
    expect(fake.starts, 1, reason: 'muting is not a second download');
    expect(fake.lastMuted, isTrue);
    expect(Music.playing.value, isFalse);

    await tester.tap(find.byType(MusicButton));
    await tester.pumpAndSettle();
    expect(fake.mutes, 2);
    expect(fake.lastMuted, isFalse);
    expect(Music.playing.value, isTrue);
  });

  test('no tap anywhere in the app starts the music', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main.contains('Music.start()'), isFalse,
        reason: 'the first tap used to fetch and play 4.8MB of audio; only the speaker may');
    expect(main.contains('onPointerDown'), isFalse);
  });
}
