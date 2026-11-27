import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

/// macOS VideoToolbox 硬解桥（Runner 内嵌 ScrcpyVideoViewPlugin）
class MirrorVtBridge {
  MirrorVtBridge._();
  static final instance = MirrorVtBridge._();

  static const _channel = MethodChannel('scrcpy_video_view');

  bool get isSupported => Platform.isMacOS;

  Future<int> createTexture() async {
    final id = await _channel.invokeMethod<int>('createTexture');
    if (id == null) throw StateError('createTexture 返回 null');
    return id;
  }

  Future<void> decodeFrame({
    required int textureId,
    required Uint8List data,
    required int presentationTimeUs,
    required bool isConfig,
    required bool isKeyFrame,
  }) {
    return _channel.invokeMethod<void>('decodeFrame', {
      'textureId': textureId,
      'data': data,
      'pts': presentationTimeUs,
      'config': isConfig,
      'keyFrame': isKeyFrame,
    });
  }

  Future<void> disposeTexture(int textureId) {
    return _channel.invokeMethod<void>('disposeTexture', {
      'textureId': textureId,
    });
  }

  Future<void> registerSessionCleanup({
    required String adbPath,
    required String serial,
    required int forwardPort,
    int? serverProcessId,
  }) {
    return _channel.invokeMethod<void>('registerSessionCleanup', {
      'adbPath': adbPath,
      'serial': serial,
      'forwardPort': forwardPort,
      'serverProcessId': serverProcessId,
    });
  }

  Future<void> clearSessionCleanup() {
    return _channel.invokeMethod<void>('clearSessionCleanup');
  }

  /// 开始播放 scrcpy raw PCM（默认 48kHz / 立体声 / s16le）
  Future<void> startAudioPlayback({
    int sampleRate = 48000,
    int channels = 2,
  }) {
    return _channel.invokeMethod<void>('startAudioPlayback', {
      'sampleRate': sampleRate,
      'channels': channels,
    });
  }

  Future<void> feedPcm(Uint8List data) {
    return _channel.invokeMethod<void>('feedPcm', {'data': data});
  }

  Future<void> stopAudioPlayback() {
    return _channel.invokeMethod<void>('stopAudioPlayback');
  }
}
