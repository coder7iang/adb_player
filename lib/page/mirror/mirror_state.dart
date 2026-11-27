/// 内嵌投屏面板状态
enum MirrorConnectionState {
  idle,
  connecting,
  streaming,
  error,
}

class MirrorState {
  final bool expanded;
  final MirrorConnectionState connection;
  final String? errorMessage;
  final String? deviceId;
  final bool preferExternal;
  /// 主窗口移动/缩放时递增（兼容旧调用）
  final int layoutTick;
  /// Windows screencap 帧序号，驱动 Image 刷新
  final int frameEpoch;

  const MirrorState({
    this.expanded = false,
    this.connection = MirrorConnectionState.idle,
    this.errorMessage,
    this.deviceId,
    this.preferExternal = false,
    this.layoutTick = 0,
    this.frameEpoch = 0,
  });

  bool get isStreaming => connection == MirrorConnectionState.streaming;
  bool get isConnecting => connection == MirrorConnectionState.connecting;

  MirrorState copyWith({
    bool? expanded,
    MirrorConnectionState? connection,
    String? errorMessage,
    String? deviceId,
    bool? preferExternal,
    int? layoutTick,
    int? frameEpoch,
    bool clearError = false,
  }) {
    return MirrorState(
      expanded: expanded ?? this.expanded,
      connection: connection ?? this.connection,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      deviceId: deviceId ?? this.deviceId,
      preferExternal: preferExternal ?? this.preferExternal,
      layoutTick: layoutTick ?? this.layoutTick,
      frameEpoch: frameEpoch ?? this.frameEpoch,
    );
  }
}
