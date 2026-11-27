import 'dart:async';

import 'package:adb_player/page/mirror/mirror_provider.dart';
import 'package:adb_player/page/mirror/mirror_state.dart';
import 'package:adb_player/services/mirror_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 右侧可收起投屏栏：画面在 Flutter 内刷新，不弹独立 scrcpy 窗。
/// 按手机实际宽高比定宽：panelW = 画面宽 + 左右各 contentPad，保证四边距一致。
class MirrorPanel extends ConsumerWidget {
  const MirrorPanel({super.key});

  static const double collapsedWidth = 22;
  static const double collapsedHeight = 72;
  /// 标题/画面统一边距（上下左右一致）
  static const double contentPad = 12;
  static const double headerHeight = 32;
  /// 无画面时按常见全面屏比例估宽
  static const double _defaultAspect = 9 / 19.5;

  static double videoAspect() {
    final session = MirrorSession.instance;
    final vw = session.videoWidth ?? session.decodedImage?.width;
    final vh = session.videoHeight ?? session.decodedImage?.height;
    if (vw != null && vh != null && vh > 0) return vw / vh;
    return _defaultAspect;
  }

  /// 用父级真实高度算宽度，避免估高偏大 → 侧栏过宽 → 右边距大于 12
  static double expandedWidthFor(BoxConstraints constraints, BuildContext context) {
    const pad = contentPad;
    final aspect = videoAspect();
    final screenCap = MediaQuery.sizeOf(context).width * 0.48;
    final maxPanelW = constraints.hasBoundedWidth
        ? screenCap.clamp(0.0, constraints.maxWidth)
        : screenCap;
    // 顶 pad + 标题行 + 标题下 pad + 底 pad
    final videoH =
        (constraints.maxHeight - headerHeight - pad * 3).clamp(1.0, constraints.maxHeight);
    final videoW = videoH * aspect;
    return (videoW + pad * 2).clamp(0.0, maxPanelW);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mirrorProvider);
    final notifier = ref.read(mirrorProvider.notifier);
    final expanded = state.expanded;

    return AnimatedBuilder(
      animation: MirrorSession.instance,
      builder: (context, _) {
        if (!expanded) {
          return _CollapsedTab(notifier: notifier);
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = expandedWidthFor(constraints, context);
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: width,
              height: constraints.maxHeight,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.96),
                border: Border(
                  left: BorderSide(color: Colors.black.withValues(alpha: 0.08)),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 16,
                    offset: const Offset(-4, 0),
                  ),
                ],
              ),
              child: _ExpandedBody(state: state, notifier: notifier),
            );
          },
        );
      },
    );
  }
}

/// 收起态：右侧小吸附条，不占满整列高度
class _CollapsedTab extends StatelessWidget {
  const _CollapsedTab({required this.notifier});
  final MirrorNotifier notifier;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.96),
      elevation: 0,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(10)),
        side: BorderSide(color: Colors.black.withValues(alpha: 0.12)),
      ),
      child: InkWell(
        onTap: () => notifier.setExpanded(true),
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(10)),
        child: SizedBox(
          width: MirrorPanel.collapsedWidth,
          height: MirrorPanel.collapsedHeight,
          child: Center(
            child: RotatedBox(
              quarterTurns: 1,
              child: Text(
                '投屏',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpandedBody extends StatefulWidget {
  const _ExpandedBody({required this.state, required this.notifier});
  final MirrorState state;
  final MirrorNotifier notifier;

  @override
  State<_ExpandedBody> createState() => _ExpandedBodyState();
}

class _ExpandedBodyState extends State<_ExpandedBody> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'mirror_keyboard');
  final TextEditingController _imeController = TextEditingController();
  String _imeLast = '';
  bool _sendingIme = false;

  @override
  void initState() {
    super.initState();
    _focusNode.onKeyEvent = _onKey;
    _imeController.addListener(_onImeTextChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryFocus());
  }

  @override
  void didUpdateWidget(covariant _ExpandedBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.isStreaming && !oldWidget.state.isStreaming) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryFocus());
    }
  }

  @override
  void dispose() {
    _imeController.removeListener(_onImeTextChanged);
    _imeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _tryFocus() {
    if (!mounted) return;
    if (widget.state.isStreaming || MirrorSession.instance.hasFrame) {
      _focusNode.requestFocus();
    }
  }

  /// 隐藏 TextField 承接系统中文输入法；提交后转到设备
  void _onImeTextChanged() {
    if (_sendingIme) return;
    final value = _imeController.text;
    if (value == _imeLast) return;

    if (value.length > _imeLast.length && value.startsWith(_imeLast)) {
      final inserted = value.substring(_imeLast.length);
      _imeLast = value;
      if (inserted.isNotEmpty) {
        unawaited(_flushImeToDevice(inserted));
      }
      return;
    }

    if (value.length < _imeLast.length && _imeLast.startsWith(value)) {
      final removed = _imeLast.length - value.length;
      _imeLast = value;
      for (var i = 0; i < removed; i++) {
        unawaited(widget.notifier.inputKeyEvent(67));
      }
      return;
    }

    // 替换/组字提交等：按整段新内容发送
    final next = value;
    _imeLast = value;
    if (next.isNotEmpty) {
      unawaited(_flushImeToDevice(next));
    }
  }

  Future<void> _flushImeToDevice(String text) async {
    await widget.notifier.inputKeyboardChar(text);
    // 清空本地缓冲，避免越积越长；不影响已上屏的设备文本
    _sendingIme = true;
    _imeController.clear();
    _imeLast = '';
    _sendingIme = false;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    // Cmd/Ctrl：留给本机（含粘贴进隐藏输入框）
    if (HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isControlPressed) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    // 退格：输入框已空时仍要删设备上的字
    if (key == LogicalKeyboardKey.backspace && _imeController.text.isEmpty) {
      unawaited(widget.notifier.inputKeyEvent(67));
      return KeyEventResult.handled;
    }

    final keyCode = _androidKeyCode(key);
    if (keyCode != null) {
      // Enter 等不要留给 TextField 换行
      unawaited(widget.notifier.inputKeyEvent(keyCode));
      return KeyEventResult.handled;
    }
    // 可打印字符交给 TextField / IME
    return KeyEventResult.ignored;
  }

  int? _androidKeyCode(LogicalKeyboardKey key) {
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      return 66;
    }
    if (key == LogicalKeyboardKey.delete) return 112;
    if (key == LogicalKeyboardKey.escape) return 4;
    if (key == LogicalKeyboardKey.tab) return 61;
    if (key == LogicalKeyboardKey.arrowUp) return 19;
    if (key == LogicalKeyboardKey.arrowDown) return 20;
    if (key == LogicalKeyboardKey.arrowLeft) return 21;
    if (key == LogicalKeyboardKey.arrowRight) return 22;
    if (key == LogicalKeyboardKey.home) return 3;
    if (key == LogicalKeyboardKey.goBack) return 4;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    const pad = MirrorPanel.contentPad;
    final state = widget.state;
    final notifier = widget.notifier;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(pad, pad, 4, 0),
          child: _Header(state: state, notifier: notifier),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(pad),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final aspect = MirrorPanel.videoAspect();
                var w = constraints.maxWidth;
                var h = w / aspect;
                if (h > constraints.maxHeight) {
                  h = constraints.maxHeight;
                  w = h * aspect;
                }
                return Align(
                  alignment: Alignment.topCenter,
                  child: Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: (_) => _focusNode.requestFocus(),
                    child: SizedBox(
                      width: w,
                      height: h,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Container(
                            foregroundDecoration: BoxDecoration(
                              border: Border.all(
                                color: Colors.black,
                                width: 1,
                              ),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                _VideoSurface(
                                  state: state,
                                  notifier: notifier,
                                ),
                                if (!state.isStreaming ||
                                    !MirrorSession.instance.hasFrame)
                                  _StatusOverlay(
                                    state: state,
                                    notifier: notifier,
                                  ),
                              ],
                            ),
                          ),
                          // 隐藏输入框：承接系统中文输入法，再转到手机
                          Positioned(
                            left: 0,
                            top: 0,
                            width: 1,
                            height: 1,
                            child: Opacity(
                              opacity: 0,
                              child: TextField(
                                controller: _imeController,
                                focusNode: _focusNode,
                                autofocus: false,
                                enableSuggestions: false,
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  isCollapsed: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                                style: const TextStyle(fontSize: 1),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _VideoSurface extends StatefulWidget {
  const _VideoSurface({required this.state, required this.notifier});
  final MirrorState state;
  final MirrorNotifier notifier;

  @override
  State<_VideoSurface> createState() => _VideoSurfaceState();
}

class _VideoSurfaceState extends State<_VideoSurface> {
  Offset? _panStart;
  Offset? _lastPanPos;
  DateTime? _panStartAt;
  bool _moved = false;
  bool _usingControl = false;

  (int, int) _xy(Offset p, int maxW, int maxH) => (
        p.dx.round().clamp(0, maxW - 1),
        p.dy.round().clamp(0, maxH - 1),
      );

  void _onPanStart(DragStartDetails d, int maxW, int maxH) {
    _panStart = d.localPosition;
    _lastPanPos = d.localPosition;
    _panStartAt = DateTime.now();
    _moved = false;
    _usingControl = MirrorSession.instance.hasControl;
    if (_usingControl) {
      final p = _xy(d.localPosition, maxW, maxH);
      widget.notifier.touchDown(p.$1, p.$2);
    }
  }

  void _onPanUpdate(DragUpdateDetails d, int maxW, int maxH) {
    _lastPanPos = d.localPosition;
    final start = _panStart;
    if (start != null && (d.localPosition - start).distance > 8) {
      _moved = true;
    }
    if (_usingControl) {
      final p = _xy(d.localPosition, maxW, maxH);
      widget.notifier.touchMove(p.$1, p.$2);
    }
  }

  void _onPanEnd(int maxW, int maxH) {
    final start = _panStart;
    final last = _lastPanPos ?? start;
    final startedAt = _panStartAt;
    final moved = _moved;
    final usedControl = _usingControl;
    _panStart = null;
    _lastPanPos = null;
    _panStartAt = null;
    _moved = false;
    _usingControl = false;
    if (start == null || last == null) return;

    final end = _xy(last, maxW, maxH);
    if (usedControl) {
      widget.notifier.touchUp(end.$1, end.$2);
      return;
    }

    // screencap 保底：抬起时发 tap/swipe
    final x1 = start.dx.round().clamp(0, maxW - 1);
    final y1 = start.dy.round().clamp(0, maxH - 1);
    if (!moved) {
      widget.notifier.inputTap(x1, y1);
      return;
    }
    final ms = startedAt == null
        ? 280
        : DateTime.now().difference(startedAt).inMilliseconds.clamp(80, 800);
    widget.notifier.inputSwipe(x1, y1, end.$1, end.$2, durationMs: ms);
  }

  void _onPanCancel(int maxW, int maxH) {
    final last = _lastPanPos ?? _panStart;
    final usedControl = _usingControl;
    _panStart = null;
    _lastPanPos = null;
    _panStartAt = null;
    _moved = false;
    _usingControl = false;
    if (usedControl && last != null) {
      final p = _xy(last, maxW, maxH);
      widget.notifier.touchUp(p.$1, p.$2);
    }
  }

  Widget _wrapTouch({
    required int maxW,
    required int maxH,
    required Widget child,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (d) => _onPanStart(d, maxW, maxH),
      onPanUpdate: (d) => _onPanUpdate(d, maxW, maxH),
      onPanEnd: (_) => _onPanEnd(maxW, maxH),
      onPanCancel: () => _onPanCancel(maxW, maxH),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: MirrorSession.instance,
      builder: (context, _) {
        final session = MirrorSession.instance;
        final texId = session.textureId;
        final w = session.videoWidth;
        final h = session.videoHeight;
        // 外层已按比例定好尺寸；左右各裁掉约 2px 编码黑边，再铺满
        if (texId != null && w != null && h != null && w > 0 && h > 0) {
          const sideCrop = 2.0;
          final cropW = (w - sideCrop * 2).clamp(1.0, w.toDouble());
          return FittedBox(
            fit: BoxFit.fill,
            child: SizedBox(
              width: cropW,
              height: h.toDouble(),
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.center,
                  minWidth: w.toDouble(),
                  maxWidth: w.toDouble(),
                  minHeight: h.toDouble(),
                  maxHeight: h.toDouble(),
                  child: _wrapTouch(
                    maxW: w,
                    maxH: h,
                    child: Texture(textureId: texId),
                  ),
                ),
              ),
            ),
          );
        }
        final image = session.decodedImage;
        if (image == null) {
          return const ColoredBox(color: Color(0xFF111114));
        }
        return FittedBox(
          fit: BoxFit.fill,
          child: SizedBox(
            width: image.width.toDouble(),
            height: image.height.toDouble(),
            child: _wrapTouch(
              maxW: image.width,
              maxH: image.height,
              child: RawImage(
                image: image,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.low,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.state, required this.notifier});
  final MirrorState state;
  final MirrorNotifier notifier;

  @override
  Widget build(BuildContext context) {
    // 外边距由父级统一控制，这里不再额外 padding，保证与画面左缘对齐
    return Row(
      children: [
        const Text(
          '实时画面',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF101828),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          MirrorSession.instance.mode == 'videotoolbox'
              ? '低延迟'
              : MirrorSession.instance.mode == 'screencap'
                  ? '截屏'
                  : '',
          style: TextStyle(
            fontSize: 10,
            color: MirrorSession.instance.mode == 'videotoolbox'
                ? const Color(0xFF12B76A)
                : const Color(0xFF98A2B3),
          ),
        ),
        const Spacer(),
        IconButton(
          tooltip: '一键截屏',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          iconSize: 18,
          onPressed: () => notifier.screenshot(),
          icon: const Icon(Icons.camera_alt_outlined),
        ),
        IconButton(
          tooltip: '重新连接',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          iconSize: 18,
          onPressed: state.isConnecting ? null : () => notifier.reconnect(),
          icon: const Icon(Icons.refresh),
        ),
        IconButton(
          tooltip: '外开 scrcpy（独立窗口，可键鼠点控）',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          iconSize: 18,
          onPressed: () => notifier.startExternal(),
          icon: const Icon(Icons.open_in_new),
        ),
        IconButton(
          tooltip: '收起',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          iconSize: 18,
          onPressed: () => notifier.setExpanded(false),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

class _StatusOverlay extends StatelessWidget {
  const _StatusOverlay({required this.state, required this.notifier});
  final MirrorState state;
  final MirrorNotifier notifier;

  @override
  Widget build(BuildContext context) {
    String text;
    switch (state.connection) {
      case MirrorConnectionState.connecting:
        text = '正在连接设备画面…';
        break;
      case MirrorConnectionState.error:
        text = state.errorMessage ?? '连接失败';
        break;
      case MirrorConnectionState.idle:
        text = '点击下方开始投屏';
        break;
      case MirrorConnectionState.streaming:
        text = '';
        break;
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state.isConnecting)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            if (state.connection == MirrorConnectionState.idle ||
                state.connection == MirrorConnectionState.error) ...[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => notifier.startSession(),
                child: Text(
                  state.connection == MirrorConnectionState.error
                      ? '重试'
                      : '开始投屏',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
