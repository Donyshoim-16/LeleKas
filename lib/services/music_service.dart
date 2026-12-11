import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

class MusicService {
  MusicService._();

  static final MusicService instance = MusicService._();

  final AudioPlayer player = AudioPlayer();

  final ValueNotifier<bool> isPlaying = ValueNotifier(false);
  final ValueNotifier<bool> isEnabled = ValueNotifier(true);

  bool initialized = false;

  Future<void> init() async {
    if (initialized) return;

    await player.setReleaseMode(ReleaseMode.loop);

    player.onPlayerStateChanged.listen((state) {
      isPlaying.value = state == PlayerState.playing;
    });

    await player.setSource(
      AssetSource('music/American Authors - Best Day Of My Life.mp3'),
    );

    initialized = true;
    await play();
  }

  Future<void> play() async {
    if (!initialized || !isEnabled.value) return;
    await player.resume();
  }

  Future<void> pause() async {
    await player.pause();
  }

  Future<void> toggle() async {
    if (isPlaying.value) {
      await pause();
    } else {
      isEnabled.value = true;
      await play();
    }
  }

  Future<void> toggleOnOff() async {
    if (isEnabled.value) {
      isEnabled.value = false;
      await pause();
    } else {
      isEnabled.value = true;
      await play();
    }
  }

  Future<void> dispose() async {
    await player.dispose();
  }
}
