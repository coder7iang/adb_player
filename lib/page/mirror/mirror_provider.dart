import 'dart:async';

import 'package:adb_player/page/main/main_provider.dart';
import 'package:adb_player/page/mirror/mirror_state.dart';
import 'package:adb_player/services/adb_service.dart';
import 'package:adb_player/services/mirror_session.dart';
import 'package:adb_player/services/scrcpy_control.dart';
import 'package:adb_player/services/scrcpy_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MirrorNotifier extends StateNotifier<MirrorState> {
  MirrorNotifier(this._ref) : super(const MirrorState()) {
    // 只在首帧/停止时改业务状态；每一帧由 MirrorSession ChangeNotifier 驱动画面
    MirrorSession.instance.onFirstFrame = () {
      if (state.connection != MirrorConnectionState.streaming) {
        state = state.copyWith(
          connection: MirrorConnectionState.streaming,
          clearError: true,
        );
      }
    };
    MirrorSession.instance.onError = (error) {
      debugPrint('[Mirror] frame error: $error');
    };
    MirrorSession.instance.onStopped = () {
      if (state.connection == MirrorConnectionState.streaming) {
        state = state.copyWith(connection: MirrorConnectionState.idle);
      }
    };

    _ref.listen<String>(
      mainProvider.select((s) => s.deviceId),
      (prev, next) {
        if (prev != next && state.connection != MirrorConnectionState.idle) {
          unawaited(stopSession(collapse: false));
        }
      },
    );
  }

  final Ref _ref;

  void setExpanded(bool expanded) {
    state = state.copyWith(expanded: expanded);
    if (!expanded) {
      unawaited(stopSession(collapse: true));
    }
  }

  void toggleExpanded() => setExpanded(!state.expanded);

  void notifyLayoutChanged() {}

  void reportVideoRect(dynamic _) {}

  Future<void> openAndStart() async {
    state = state.copyWith(expanded: true, preferExternal: false);
    await startSession();
  }

  Future<void> startSession() async {
    final deviceId = _ref.read(mainProvider).deviceId;
    if (deviceId.isEmpty) {
      state = state.copyWith(
        connection: MirrorConnectionState.error,
        errorMessage: '请先连接并选择设备',
      );
      return;
    }

    // 列表里可能还留着旧 serial，但设备已断开
    final online = await AdbService.instance.getDeviceList();
    if (!online.any((d) => d.id == deviceId)) {
      state = state.copyWith(
        connection: MirrorConnectionState.error,
        errorMessage: '设备未连接',
      );
      return;
    }

    state = state.copyWith(
      expanded: true,
      connection: MirrorConnectionState.connecting,
      clearError: true,
      deviceId: deviceId,
    );

    try {
      // start 内部会等到首帧（或失败抛错）；不要提前标 streaming，否则会黑屏
      await MirrorSession.instance.start(deviceId: deviceId);
      if (MirrorSession.instance.hasFrame) {
        state = state.copyWith(
          connection: MirrorConnectionState.streaming,
          clearError: true,
        );
      } else {
        state = state.copyWith(
          connection: MirrorConnectionState.error,
          errorMessage: '已连接但未收到画面',
        );
      }
    } catch (e, st) {
      debugPrint('[Mirror] start failed: $e\n$st');
      state = state.copyWith(
        connection: MirrorConnectionState.error,
        errorMessage: _friendlyError(e),
      );
    }
  }

  String _friendlyError(Object e) {
    final raw = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
    final lower = raw.toLowerCase();
    if (lower.contains('device') &&
        (lower.contains('not found') ||
            lower.contains('offline') ||
            lower.contains('unauthorized'))) {
      return '设备未连接';
    }
    if (raw.contains('未选中设备') || raw.contains('未连接')) {
      return '设备未连接';
    }
    if (raw.contains('screencap') || raw.contains('无法获取设备画面')) {
      return '无法获取画面，请确认设备已连接';
    }
    if (raw.contains('ADB 不可用')) {
      return 'ADB 不可用';
    }
    return raw;
  }

  Future<void> reconnect() async {
    await stopSession(collapse: false);
    await startSession();
  }

  Future<void> stopSession({bool collapse = false}) async {
    await MirrorSession.instance.stop();
    state = state.copyWith(
      expanded: collapse ? false : state.expanded,
      connection: MirrorConnectionState.idle,
      clearError: true,
    );
  }

  Future<void> startExternal() async {
    await stopSession(collapse: false);
    state = state.copyWith(preferExternal: true, expanded: true);
    final ok = await ScrcpyService.instance.startMirroring();
    if (!ok) {
      state = state.copyWith(
        connection: MirrorConnectionState.error,
        errorMessage: '外开投屏启动失败',
      );
    }
  }

  Future<void> pressBack() => AdbService.instance.pressBack();
  Future<void> pressHome() => AdbService.instance.pressHome();
  Future<void> pressMenu() => AdbService.instance.pressMenu();

  /// 投屏键盘：优先 scrcpy control（中文走剪贴板粘贴），否则 adb
  Future<void> inputKeyboardChar(String character) async {
    if (MirrorSession.instance.injectText(character)) return;
    await AdbService.instance.inputText(character);
  }

  Future<void> inputKeyEvent(int keyCode) async {
    if (MirrorSession.instance.injectKeyClick(keyCode)) return;
    await AdbService.instance.inputKeyEvent(keyCode);
  }

  /// 触控按下/移动/抬起（视频坐标）；有 control 时流式注入
  void touchDown(int x, int y) {
    if (MirrorSession.instance.injectTouch(
      action: ScrcpyControl.actionDown,
      x: x,
      y: y,
    )) {
      return;
    }
    // 无 control 时等抬起再 tap/swipe
  }

  void touchMove(int x, int y) {
    MirrorSession.instance.injectTouch(
      action: ScrcpyControl.actionMove,
      x: x,
      y: y,
    );
  }

  void touchUp(int x, int y) {
    if (MirrorSession.instance.injectTouch(
      action: ScrcpyControl.actionUp,
      x: x,
      y: y,
      pressure: 0,
    )) {
      return;
    }
  }

  /// [x]/[y] 为画面/视频坐标系；仅 adb 保底路径使用
  Future<void> inputTap(int x, int y) {
    final p = _mapToDevice(x, y);
    return AdbService.instance.inputTap(p.$1, p.$2);
  }

  Future<void> inputSwipe(
    int x1,
    int y1,
    int x2,
    int y2, {
    int durationMs = 280,
  }) {
    final a = _mapToDevice(x1, y1);
    final b = _mapToDevice(x2, y2);
    return AdbService.instance.inputSwipe(
      a.$1,
      a.$2,
      b.$1,
      b.$2,
      durationMs: durationMs,
    );
  }

  (int, int) _mapToDevice(int vx, int vy) {
    final session = MirrorSession.instance;
    final vw = session.videoWidth ?? session.decodedImage?.width;
    final vh = session.videoHeight ?? session.decodedImage?.height;
    final dw = session.deviceWidth ?? vw;
    final dh = session.deviceHeight ?? vh;
    if (vw == null || vh == null || dw == null || dh == null || vw == 0 || vh == 0) {
      return (vx, vy);
    }
    return (
      (vx * dw / vw).round().clamp(0, dw - 1),
      (vy * dh / vh).round().clamp(0, dh - 1),
    );
  }

  Future<void> screenshot() async {
    await AdbService.instance.screenshot();
  }
}

final mirrorProvider =
    StateNotifierProvider<MirrorNotifier, MirrorState>((ref) {
  return MirrorNotifier(ref);
});
