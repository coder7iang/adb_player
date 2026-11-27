import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// scrcpy 3.x 控制通道客户端（与 v3.3.4 control_msg 格式对齐）
class ScrcpyControl {
  ScrcpyControl(this._socket);

  final Socket _socket;
  bool _closed = false;

  static const int typeInjectKeycode = 0;
  static const int typeInjectText = 1;
  static const int typeInjectTouch = 2;
  static const int typeSetClipboard = 9;

  static const int actionDown = 0;
  static const int actionUp = 1;
  static const int actionMove = 2;

  /// SC_POINTER_ID_GENERIC_FINGER = (uint64)-2
  static const int pointerFinger = 0xFFFFFFFFFFFFFFFE;

  bool get isOpen => !_closed;

  void close() {
    if (_closed) return;
    _closed = true;
    try {
      _socket.destroy();
    } catch (_) {}
  }

  /// 触摸：坐标与 [screenW]/[screenH] 同一坐标系（一般为视频宽高）
  void injectTouch({
    required int action,
    required int x,
    required int y,
    required int screenW,
    required int screenH,
    double pressure = 1.0,
    int pointerId = pointerFinger,
  }) {
    if (_closed) return;
    final buf = Uint8List(32);
    final bd = ByteData.sublistView(buf);
    buf[0] = typeInjectTouch;
    buf[1] = action & 0xff;
    bd.setUint64(2, pointerId, Endian.big);
    bd.setInt32(10, x, Endian.big);
    bd.setInt32(14, y, Endian.big);
    bd.setUint16(18, screenW.clamp(0, 0xffff), Endian.big);
    bd.setUint16(20, screenH.clamp(0, 0xffff), Endian.big);
    bd.setUint16(22, _floatToU16fp(pressure), Endian.big);
    bd.setUint32(24, 0, Endian.big); // action_button
    bd.setUint32(28, 0, Endian.big); // buttons
    _write(buf);
  }

  void injectKeycode({
    required int action,
    required int keycode,
    int repeat = 0,
    int metastate = 0,
  }) {
    if (_closed) return;
    final buf = Uint8List(14);
    final bd = ByteData.sublistView(buf);
    buf[0] = typeInjectKeycode;
    buf[1] = action & 0xff;
    bd.setUint32(2, keycode, Endian.big);
    bd.setUint32(6, repeat, Endian.big);
    bd.setUint32(10, metastate, Endian.big);
    _write(buf);
  }

  void injectKeyClick(int keycode, {int metastate = 0}) {
    injectKeycode(action: actionDown, keycode: keycode, metastate: metastate);
    injectKeycode(action: actionUp, keycode: keycode, metastate: metastate);
  }

  /// ASCII 可映射字符；中文请用 [setClipboardAndPaste]
  void injectText(String text) {
    if (_closed || text.isEmpty) return;
    final payload = utf8.encode(text);
    if (payload.length > 300) {
      // 协议上限 300，超长走剪贴板
      setClipboardAndPaste(text);
      return;
    }
    final buf = Uint8List(1 + 4 + payload.length);
    final bd = ByteData.sublistView(buf);
    buf[0] = typeInjectText;
    bd.setUint32(1, payload.length, Endian.big);
    buf.setRange(5, 5 + payload.length, payload);
    _write(buf);
  }

  /// 与 scrcpy 一致：设剪贴板并粘贴（支持中文 Unicode）
  void setClipboardAndPaste(String text) {
    if (_closed || text.isEmpty) return;
    final payload = utf8.encode(text);
    const maxLen = (1 << 18) - 14;
    final use = payload.length > maxLen ? payload.sublist(0, maxLen) : payload;
    final buf = Uint8List(10 + 4 + use.length);
    final bd = ByteData.sublistView(buf);
    buf[0] = typeSetClipboard;
    bd.setUint64(1, 0, Endian.big); // sequence=0 不需要 ack
    buf[9] = 1; // paste=true
    bd.setUint32(10, use.length, Endian.big);
    buf.setRange(14, 14 + use.length, use);
    _write(buf);
  }

  /// 智能文本：非 ASCII 走剪贴板粘贴，否则 injectText
  void injectOrPasteText(String text) {
    if (text.isEmpty) return;
    if (text.runes.any((r) => r > 0x7f)) {
      setClipboardAndPaste(text);
    } else {
      injectText(text);
    }
  }

  void _write(Uint8List data) {
    if (_closed) return;
    try {
      _socket.add(data);
    } catch (e) {
      debugPrint('[ScrcpyControl] write failed: $e');
      close();
    }
  }

  static int _floatToU16fp(double f) {
    final c = f.clamp(0.0, 1.0);
    return (c * 0xffff).round().clamp(0, 0xffff);
  }
}
