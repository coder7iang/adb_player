import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:adb_player/services/adb_service.dart';
import 'package:adb_player/services/mirror_vt_bridge.dart';
import 'package:adb_player/services/scrcpy_control.dart';
import 'package:adb_player/services/scrcpy_service.dart';
import 'package:flutter/foundation.dart';

/// 内嵌投屏：
/// - macOS：scrcpy-server H.264 + VideoToolbox Texture（低延迟）
/// - 其他 / 失败：screencap 保底
class MirrorSession extends ChangeNotifier {
  MirrorSession._();
  static final MirrorSession instance = MirrorSession._();

  static const _h264CodecId = 0x68323634;
  /// scrcpy AudioCodec.RAW = 'raw' 四字节
  static const _rawAudioCodecId = 0x00726177;
  static const _remoteServerPath = '/data/local/tmp/adbplayer-scrcpy-server.jar';
  static const _configFlag = 1 << 63;
  static const _keyFrameFlag = 1 << 62;
  static const _ptsMask = _keyFrameFlag - 1;

  void Function()? onFirstFrame;
  void Function(Object error)? onError;
  void Function()? onStopped;

  /// VideoToolbox 纹理（mac 低延迟路径）
  int? textureId;
  int? videoWidth;
  int? videoHeight;
  /// 设备物理分辨率（input tap/swipe 用）；可能与视频编码尺寸不同
  int? deviceWidth;
  int? deviceHeight;

  /// screencap 路径用的位图
  ui.Image? decodedImage;
  int frameTick = 0;
  String mode = 'idle';

  bool get isRunning => _running;
  bool get hasFrame =>
      decodedImage != null || (textureId != null && videoWidth != null);

  bool _stopping = false;
  bool _running = false;
  bool _firstFrameSent = false;
  Completer<void>? _firstFrameCompleter;

  Process? _serverProcess;
  Socket? _socket;
  Socket? _audioSocket;
  ScrcpyControl? _control;
  int? _forwardPort;
  String? _serial;
  String? _adbPath;
  bool _audioPlaying = false;

  Timer? _screencapTimer;
  bool _screencapBusy = false;

  /// 是否已接通 scrcpy 控制通道（触控/中文输入走这条，不经 adb shell）
  bool get hasControl => _control?.isOpen == true;

  Future<void> start({required String deviceId}) async {
    await stop();
    _stopping = false;
    _running = true;
    _firstFrameSent = false;
    _firstFrameCompleter = Completer<void>();
    _serial = deviceId;

    if (deviceId.isEmpty) throw Exception('未选中设备');
    final adbPath = AdbService.instance.adbPath;
    if (adbPath.isEmpty) throw Exception('ADB 不可用');
    _adbPath = adbPath;

    await ScrcpyService.instance.checkScrcpy();
    final scrcpyPath = ScrcpyService.instance.scrcpyPath;
    final display = await AdbService.instance.getDisplaySize();
    deviceWidth = display?.width;
    deviceHeight = display?.height;
    debugPrint('[MirrorSession] display=${deviceWidth}x$deviceHeight');

    if (Platform.isMacOS &&
        MirrorVtBridge.instance.isSupported &&
        scrcpyPath.isNotEmpty) {
      try {
        await _startVideoToolbox(
          deviceId: deviceId,
          adbPath: adbPath,
          scrcpyPath: scrcpyPath,
        );
        mode = 'videotoolbox';
        debugPrint('[MirrorSession] VideoToolbox 低延迟模式，等待首帧…');
        final got = await _waitFirstFrame(const Duration(seconds: 4));
        if (got) {
          debugPrint('[MirrorSession] VideoToolbox OK');
          return;
        }
        debugPrint('[MirrorSession] VT 首帧超时，回退 screencap');
        await _cleanupVt();
      } catch (e, st) {
        debugPrint('[MirrorSession] VT 失败，回退 screencap: $e\n$st');
        await _cleanupVt();
      }
    }

    _firstFrameCompleter = Completer<void>();
    await _startScreencap(deviceId: deviceId, adbPath: adbPath);
    mode = 'screencap';
    final got = await _waitFirstFrame(const Duration(seconds: 5));
    if (!got && !_stopping) {
      throw Exception('无法获取画面，请确认设备已连接');
    }
  }

  Future<bool> _waitFirstFrame(Duration timeout) async {
    if (_firstFrameSent) return true;
    final c = _firstFrameCompleter;
    if (c == null) return false;
    try {
      await c.future.timeout(timeout);
      return _firstFrameSent;
    } catch (_) {
      return _firstFrameSent;
    }
  }

  Future<void> _startVideoToolbox({
    required String deviceId,
    required String adbPath,
    required String scrcpyPath,
  }) async {
    final version = await _scrcpyVersion(scrcpyPath);
    final serverPath = await _findServerBinary(scrcpyPath);
    await _removeStaleForwards(adbPath, deviceId);

    final scid = 0x5cf10000 | Random.secure().nextInt(0x10000);
    final scidHex = scid.toRadixString(16).padLeft(8, '0');
    final socketName = 'scrcpy_$scidHex';

    await _runAdb(adbPath, deviceId, ['push', serverPath, _remoteServerPath]);
    final forward = await _runAdb(adbPath, deviceId, [
      'forward',
      'tcp:0',
      'localabstract:$socketName',
    ]);
    final port = int.tryParse('${forward.stdout}'.trim());
    if (port == null) throw Exception('adb forward 未返回端口');
    _forwardPort = port;

    final texId = await MirrorVtBridge.instance.createTexture();
    textureId = texId;
    notifyListeners();

    await MirrorVtBridge.instance.registerSessionCleanup(
      adbPath: adbPath,
      serial: deviceId,
      forwardPort: port,
    );

    _serverProcess = await Process.start(adbPath, [
      '-s',
      deviceId,
      'shell',
      'CLASSPATH=$_remoteServerPath',
      'app_process',
      '/',
      'com.genymobile.scrcpy.Server',
      version,
      'scid=$scidHex',
      'tunnel_forward=true',
      'audio=true',
      // raw PCM：本机 AudioQueue 直接播，免 Opus 解码
      'audio_codec=raw',
      // Android 13+：捕获时仍保留手机出声，避免电脑端失败时两边都静音
      'audio_dup=true',
      'control=true',
      'cleanup=false',
      'send_device_meta=false',
      'video_codec=h264',
      'video_bit_rate=8000000',
      'max_fps=60',
      'max_size=1920',
      // 缩短编码端 GOP，界面变化后更快出新关键帧，触控反馈更跟手
      'video_codec_options=i-frame-interval=1',
    ]);
    await MirrorVtBridge.instance.registerSessionCleanup(
      adbPath: adbPath,
      serial: deviceId,
      forwardPort: port,
      serverProcessId: _serverProcess!.pid,
    );
    _pipeLogs(_serverProcess!.stderr);
    _pipeLogs(_serverProcess!.stdout);

    // tunnel_forward 接受顺序：视频 → 音频 → 控制
    final reader = await _connectVideo(port);
    final audioSocket = await _connectSocket(port, label: 'audio');
    _audioSocket = audioSocket;
    final controlSocket = await _connectSocket(port, label: 'control');
    _control = ScrcpyControl(controlSocket);
    debugPrint('[MirrorSession] audio+control socket OK');

    final codecHeader = ByteData.sublistView(await reader.readExactly(12));
    final codecId = codecHeader.getUint32(0, Endian.big);
    if (codecId != _h264CodecId) {
      throw Exception('非 H.264: 0x${codecId.toRadixString(16)}');
    }
    videoWidth = codecHeader.getUint32(4, Endian.big);
    videoHeight = codecHeader.getUint32(8, Endian.big);
    debugPrint('[MirrorSession] VT ${videoWidth}x$videoHeight tex=$texId');
    notifyListeners();

    unawaited(_readAndDecode(reader, texId));
    unawaited(_readAndPlayAudio(_SocketByteReader(audioSocket)));
  }

  Future<void> _readAndPlayAudio(_SocketByteReader reader) async {
    try {
      final idBytes = await reader.readExactly(4);
      final codecId = ByteData.sublistView(idBytes).getUint32(0, Endian.big);
      debugPrint(
        '[MirrorSession] audio codecId=0x${codecId.toRadixString(16)}',
      );
      if (codecId == 0) {
        debugPrint('[MirrorSession] 设备未开启音频（需 Android 11+）');
        return;
      }
      if (codecId == 1) {
        debugPrint('[MirrorSession] 音频配置失败，跳过');
        return;
      }
      if (codecId != _rawAudioCodecId) {
        debugPrint(
          '[MirrorSession] 暂不支持音频编码 0x${codecId.toRadixString(16)}，期望 raw',
        );
        return;
      }
      await MirrorVtBridge.instance.startAudioPlayback(
        sampleRate: 48000,
        channels: 2,
      );
      _audioPlaying = true;
      debugPrint('[MirrorSession] PCM 音频播放已启动');
      var n = 0;
      while (_running && !_stopping) {
        final headerBytes = await reader.readExactly(12);
        final data = ByteData.sublistView(headerBytes);
        final ptsAndFlags = data.getUint64(0, Endian.big);
        final packetSize = data.getUint32(8, Endian.big);
        final isConfig = ptsAndFlags & _configFlag != 0;
        if (packetSize == 0 || packetSize > 1 * 1024 * 1024) {
          throw Exception('非法 audio packetSize=$packetSize');
        }
        final payload = await reader.readExactly(packetSize);
        if (isConfig || payload.isEmpty) continue;
        n++;
        if (n <= 3 || n == 50) {
          debugPrint('[MirrorSession] pcm #$n bytes=${payload.length}');
        }
        // 不 await，避免堵住收音
        unawaited(MirrorVtBridge.instance.feedPcm(payload));
      }
    } catch (e, st) {
      if (_stopping || !_running) return;
      debugPrint('[MirrorSession] audio read error: $e\n$st');
    }
  }

  /// 触控（视频坐标系）；无 control 时返回 false
  bool injectTouch({
    required int action,
    required int x,
    required int y,
    double pressure = 1.0,
  }) {
    final c = _control;
    final w = videoWidth ?? deviceWidth;
    final h = videoHeight ?? deviceHeight;
    if (c == null || !c.isOpen || w == null || h == null) return false;
    c.injectTouch(
      action: action,
      x: x.clamp(0, w - 1),
      y: y.clamp(0, h - 1),
      screenW: w,
      screenH: h,
      pressure: pressure,
    );
    return true;
  }

  bool injectKeyClick(int keycode) {
    final c = _control;
    if (c == null || !c.isOpen) return false;
    c.injectKeyClick(keycode);
    return true;
  }

  /// 文本：中文等走 SET_CLIPBOARD+paste，ASCII 走 INJECT_TEXT
  bool injectText(String text) {
    final c = _control;
    if (c == null || !c.isOpen || text.isEmpty) return false;
    c.injectOrPasteText(text);
    return true;
  }

  Future<void> _readAndDecode(_SocketByteReader reader, int texId) async {
    var n = 0;
    try {
      while (_running && !_stopping) {
        final headerBytes = await reader.readExactly(12);
        final data = ByteData.sublistView(headerBytes);
        final ptsAndFlags = data.getUint64(0, Endian.big);
        final packetSize = data.getUint32(8, Endian.big);
        final isConfig = ptsAndFlags & _configFlag != 0;
        final isKeyFrame = ptsAndFlags & _keyFrameFlag != 0;
        final pts = ptsAndFlags & _ptsMask;
        if (packetSize == 0 || packetSize > 16 * 1024 * 1024) {
          throw Exception('非法 packetSize=$packetSize');
        }
        var payload = await reader.readExactly(packetSize);
        payload = _ensureAnnexB(payload);
        n++;
        if (n <= 3) {
          debugPrint(
            '[MirrorSession] vt pkt#$n size=${payload.length} '
            'cfg=$isConfig key=$isKeyFrame',
          );
        }
        // 不要 await：等 MethodChannel/解码会堵住收流，点完真机已变、投屏还慢半拍
        unawaited(
          MirrorVtBridge.instance.decodeFrame(
            textureId: texId,
            data: payload,
            presentationTimeUs: pts,
            isConfig: isConfig,
            isKeyFrame: isKeyFrame,
          ),
        );
        // Texture 由原生 textureFrameAvailable 刷新，不必每帧 notifyListeners
        if (!isConfig && !_firstFrameSent) {
          frameTick++;
          notifyListeners();
          _markFirstFrame();
        }
      }
    } catch (e) {
      if (_stopping || !_running) return;
      debugPrint('[MirrorSession] VT read/decode error: $e');
      onError?.call(e);
    }
  }

  Uint8List _ensureAnnexB(Uint8List input) {
    if (input.length >= 4 &&
        input[0] == 0 &&
        input[1] == 0 &&
        (input[2] == 1 || (input[2] == 0 && input[3] == 1))) {
      return input;
    }
    final out = BytesBuilder(copy: false);
    var i = 0;
    final bd = ByteData.sublistView(input);
    var ok = false;
    while (i + 4 <= input.length) {
      final len = bd.getUint32(i);
      i += 4;
      if (len <= 0 || i + len > input.length) {
        ok = false;
        break;
      }
      out.add([0, 0, 0, 1]);
      out.add(Uint8List.sublistView(input, i, i + len));
      i += len;
      ok = true;
    }
    if (ok && out.length > 0) return out.takeBytes();
    return (BytesBuilder(copy: false)
          ..add([0, 0, 0, 1])
          ..add(input))
        .takeBytes();
  }

  Future<_SocketByteReader> _connectVideo(int port) async {
    final deadline = DateTime.now().add(const Duration(seconds: 6));
    Object? lastError;
    while (_running && !_stopping && DateTime.now().isBefore(deadline)) {
      Socket? socket;
      try {
        socket = await Socket.connect(
          InternetAddress.loopbackIPv4,
          port,
          timeout: const Duration(milliseconds: 400),
        );
        socket.setOption(SocketOption.tcpNoDelay, true);
        final reader = _SocketByteReader(socket);
        // 首个连接带 dummy byte，用于探测连通
        await reader.readExactly(1).timeout(const Duration(milliseconds: 800));
        _socket = socket;
        return reader;
      } catch (e) {
        lastError = e;
        socket?.destroy();
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
    throw Exception('连接 scrcpy 视频通道超时: $lastError');
  }

  Future<Socket> _connectSocket(int port, {required String label}) async {
    final deadline = DateTime.now().add(const Duration(seconds: 4));
    Object? lastError;
    while (_running && !_stopping && DateTime.now().isBefore(deadline)) {
      try {
        final socket = await Socket.connect(
          InternetAddress.loopbackIPv4,
          port,
          timeout: const Duration(milliseconds: 400),
        );
        socket.setOption(SocketOption.tcpNoDelay, true);
        // 非首个连接无 dummy byte（已在视频连接发过）
        return socket;
      } catch (e) {
        lastError = e;
        await Future<void>.delayed(const Duration(milliseconds: 80));
      }
    }
    throw Exception('连接 scrcpy $label 通道超时: $lastError');
  }

  Future<void> _startScreencap({
    required String deviceId,
    required String adbPath,
  }) async {
    await _pullScreencap(adbPath: adbPath, deviceId: deviceId, throwOnError: true);
    _screencapTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      unawaited(_pullScreencap(adbPath: adbPath, deviceId: deviceId));
    });
  }

  Future<void> _pullScreencap({
    required String adbPath,
    required String deviceId,
    bool throwOnError = false,
  }) async {
    if (_screencapBusy || _stopping) return;
    _screencapBusy = true;
    try {
      final proc = await Process.start(
        adbPath,
        ['-s', deviceId, 'exec-out', 'screencap', '-p'],
      );
      final builder = BytesBuilder(copy: false);
      await for (final chunk in proc.stdout) {
        builder.add(chunk);
      }
      final code = await proc.exitCode.timeout(const Duration(seconds: 8));
      if (code != 0) {
        throw Exception('无法获取画面，请确认设备已连接');
      }
      final bytes = builder.takeBytes();
      if (bytes.length < 100) {
        throw Exception('无法获取画面，请确认设备已连接');
      }
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      if (_stopping) {
        frame.image.dispose();
        return;
      }
      final old = decodedImage;
      decodedImage = frame.image;
      frameTick++;
      old?.dispose();
      notifyListeners();
      _markFirstFrame();
    } catch (e) {
      if (_stopping) return;
      debugPrint('[MirrorSession] screencap error: $e');
      if (throwOnError) rethrow;
    } finally {
      _screencapBusy = false;
    }
  }

  void _markFirstFrame() {
    if (_firstFrameSent) return;
    _firstFrameSent = true;
    final c = _firstFrameCompleter;
    if (c != null && !c.isCompleted) c.complete();
    onFirstFrame?.call();
  }

  Future<String> _scrcpyVersion(String scrcpyPath) async {
    final result = await Process.run(scrcpyPath, ['--version']);
    final match = RegExp(r'^scrcpy\s+(\S+)', multiLine: true)
        .firstMatch('${result.stdout}');
    if (result.exitCode != 0 || match == null) {
      throw Exception('无法解析 scrcpy 版本');
    }
    return match.group(1)!;
  }

  Future<String> _findServerBinary(String scrcpyPath) async {
    final fromService = await ScrcpyService.instance.findServerJar();
    final candidates = <String?>[
      fromService,
      Platform.environment['SCRCPY_SERVER_PATH'],
      '${File(scrcpyPath).parent.path}${Platform.pathSeparator}scrcpy-server',
      '${File(scrcpyPath).parent.path}${Platform.pathSeparator}scrcpy-server.jar',
      '/opt/homebrew/share/scrcpy/scrcpy-server',
      '/usr/local/share/scrcpy/scrcpy-server',
    ];
    for (final c in candidates) {
      if (c != null && await File(c).exists()) return c;
    }
    throw Exception('未找到 scrcpy-server');
  }

  Future<ProcessResult> _runAdb(
    String adbPath,
    String serial,
    List<String> args,
  ) async {
    final result = await Process.run(adbPath, ['-s', serial, ...args]);
    if (result.exitCode != 0) {
      throw Exception('adb ${args.first} 失败: ${result.stderr}');
    }
    return result;
  }

  Future<void> _removeStaleForwards(String adbPath, String serial) async {
    final result = await Process.run(adbPath, ['forward', '--list']);
    if (result.exitCode != 0) return;
    for (final line in const LineSplitter().convert('${result.stdout}')) {
      final cols = line.trim().split(RegExp(r'\s+'));
      if (cols.length == 3 &&
          cols[0] == serial &&
          cols[1].startsWith('tcp:') &&
          cols[2].startsWith('localabstract:scrcpy_5cf1')) {
        await Process.run(adbPath, ['-s', serial, 'forward', '--remove', cols[1]]);
      }
    }
  }

  void _pipeLogs(Stream<List<int>> stream) {
    stream.transform(utf8.decoder).transform(const LineSplitter()).listen((l) {
      if (l.trim().isNotEmpty) debugPrint('[scrcpy-server] $l');
    });
  }

  Future<void> _cleanupVt() async {
    _control?.close();
    _control = null;
    _audioSocket?.destroy();
    _audioSocket = null;
    _socket?.destroy();
    _socket = null;
    if (_audioPlaying) {
      _audioPlaying = false;
      try {
        await MirrorVtBridge.instance.stopAudioPlayback();
      } catch (_) {}
    }
    final server = _serverProcess;
    _serverProcess = null;
    if (server != null) {
      try {
        server.kill(ProcessSignal.sigint);
        await server.exitCode.timeout(const Duration(seconds: 2));
      } catch (_) {
        try {
          server.kill();
        } catch (_) {}
      }
    }
    final port = _forwardPort;
    final adb = _adbPath;
    final serial = _serial;
    _forwardPort = null;
    if (port != null && adb != null && serial != null) {
      await Process.run(adb, ['-s', serial, 'forward', '--remove', 'tcp:$port']);
      await Process.run(adb, ['-s', serial, 'shell', 'rm', '-f', _remoteServerPath]);
    }
    final tid = textureId;
    textureId = null;
    videoWidth = null;
    videoHeight = null;
    deviceWidth = null;
    deviceHeight = null;
    if (tid != null) {
      try {
        await MirrorVtBridge.instance.disposeTexture(tid);
      } catch (_) {}
    }
    try {
      await MirrorVtBridge.instance.clearSessionCleanup();
    } catch (_) {}
  }

  Future<void> stop() async {
    _stopping = true;
    _running = false;
    _screencapTimer?.cancel();
    _screencapTimer = null;
    await _cleanupVt();
    decodedImage?.dispose();
    decodedImage = null;
    frameTick = 0;
    mode = 'idle';
    final c = _firstFrameCompleter;
    if (c != null && !c.isCompleted) c.complete();
    _firstFrameCompleter = null;
    notifyListeners();
    onStopped?.call();
    _stopping = false;
  }
}

class _SocketByteReader {
  _SocketByteReader(Socket socket) : _iterator = StreamIterator(socket);

  final StreamIterator<List<int>> _iterator;
  Uint8List _chunk = Uint8List(0);
  int _offset = 0;

  Future<Uint8List> readExactly(int length) async {
    final result = Uint8List(length);
    var written = 0;
    while (written < length) {
      if (_offset >= _chunk.length) {
        if (!await _iterator.moveNext()) {
          throw const SocketException('scrcpy video socket closed');
        }
        _chunk = Uint8List.fromList(_iterator.current);
        _offset = 0;
      }
      final count = min(length - written, _chunk.length - _offset);
      result.setRange(written, written + count, _chunk, _offset);
      written += count;
      _offset += count;
    }
    return result;
  }
}
