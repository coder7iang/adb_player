import 'dart:io';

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
}
