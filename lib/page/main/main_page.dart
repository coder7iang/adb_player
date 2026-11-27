import 'dart:io';

import 'package:adb_player/page/about/about_page.dart';
import 'package:adb_player/page/feature/feature_background.dart';
import 'package:adb_player/page/handbook/handbook_page.dart';
import 'package:adb_player/page/log/android_log_page.dart';
import 'package:adb_player/page/feature/feature_page.dart';
import 'package:adb_player/page/flie/file_manager_page.dart';
import 'package:adb_player/page/main/main_provider.dart';
import 'package:adb_player/page/main/main_state.dart';
import 'package:adb_player/page/mirror/mirror_panel.dart';
import 'package:adb_player/page/mirror/mirror_provider.dart';
import 'package:adb_player/page/play/play_page.dart';
import 'package:adb_player/page/setting/setting_page.dart';
import 'package:adb_player/services/mirror_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:window_manager/window_manager.dart';

class MainPage extends ConsumerStatefulWidget {
  const MainPage({Key? key}) : super(key: key);

  @override
  ConsumerState<MainPage> createState() => _MainPageState();
}

class _MainPageState extends ConsumerState<MainPage> with WindowListener {
  /// 隐蔽入口：↑↑↓↓←←→→
  static const _joyKonami = <LogicalKeyboardKey>[
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.arrowRight,
  ];

  int _joySeqIndex = 0;
  DateTime? _joyLastKeyAt;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    HardwareKeyboard.instance.addHandler(_onJoyKonamiKey);
    // 初始化主页面
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(mainProvider.notifier).init();
    });
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    HardwareKeyboard.instance.removeHandler(_onJoyKonamiKey);
    // 退出时关掉内嵌 scrcpy，避免残留悬浮窗
    MirrorSession.instance.stop();
    super.dispose();
  }

  @override
  void onWindowMove() {
    ref.read(mirrorProvider.notifier).notifyLayoutChanged();
  }

  @override
  void onWindowResize() {
    onWindowMove();
  }

  bool _onJoyKonamiKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;

    final key = event.logicalKey;
    final isArrow = key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight;
    if (!isArrow) {
      _joySeqIndex = 0;
      return false;
    }

    final now = DateTime.now();
    // 按键间隔过长则从头来
    if (_joyLastKeyAt != null &&
        now.difference(_joyLastKeyAt!) > const Duration(seconds: 3)) {
      _joySeqIndex = 0;
    }
    _joyLastKeyAt = now;

    if (key == _joyKonami[_joySeqIndex]) {
      _joySeqIndex++;
      if (_joySeqIndex >= _joyKonami.length) {
        _joySeqIndex = 0;
        ref.read(mainProvider.notifier).selectPage(5);
      }
    } else {
      // 错键时：若正好是序列开头则从 1 继续，否则清零
      _joySeqIndex = key == _joyKonami[0] ? 1 : 0;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final mainState = ref.watch(mainProvider);
    final mainNotifier = ref.read(mainProvider.notifier);

    return Stack(
      fit: StackFit.expand,
      children: [
        const FeatureBackground(),
        Column(
          children: [
            _buildTitleBar(mainState),
            Expanded(
              // 投屏侧栏叠在功能区之上，展开时覆盖而不是挤压布局
              child: Stack(
                children: [
                  Row(
                    children: <Widget>[
                      Container(
                        width: 200,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.3),
                          border: Border(
                            right: BorderSide(
                              color: Colors.black.withValues(alpha: 0.06),
                            ),
                          ),
                        ),
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            Image.asset(
                              "images/app_icon.png",
                              width: 50,
                              height: 50,
                            ),
                            const SizedBox(height: 4),
                            devicesView(mainState, mainNotifier),
                            const SizedBox(height: 20),
                            _leftItem(
                              "images/ic_feature.svg",
                              "快捷功能",
                              1,
                              mainState,
                              mainNotifier,
                            ),
                            _leftItem(
                              "images/ic_folder.svg",
                              "文件管理",
                              2,
                              mainState,
                              mainNotifier,
                            ),
                            _leftItem(
                              "images/ic_log.svg",
                              "日志管理",
                              3,
                              mainState,
                              mainNotifier,
                            ),
                            _leftItem(
                              "images/ic_settings.svg",
                              "设置页面",
                              4,
                              mainState,
                              mainNotifier,
                            ),
                            _leftItem(
                              "images/ic_about.svg",
                              "关于页面",
                              6,
                              mainState,
                              mainNotifier,
                            ),
                            const Spacer(),
                            _buildHandbookEntry(mainState, mainNotifier),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ColoredBox(
                          color: Colors.white.withValues(alpha: 0),
                          child: buildContent(
                            mainState.selectedIndex,
                            mainState.deviceId,
                            mainState.adbPath,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Positioned.fill(
                    child: Align(
                      // 靠上吸附，略低于更靠上的位置
                      alignment: Alignment(1, -0.52),
                      child: MirrorPanel(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTitleBar(MainState state) {
    final isDesktop = Platform.isMacOS || Platform.isWindows || Platform.isLinux;
    if (!isDesktop) {
      return const SizedBox.shrink();
    }
    return DragToMoveArea(
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.3),
          border: Border(
            bottom: BorderSide(color: Colors.black.withValues(alpha: 0.06)),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            const Spacer(),
            if (!Platform.isMacOS) ..._windowsButtons(),
          ],
        ),
      ),
    );
  }

  List<Widget> _windowsButtons() {
    return [
      _titleBarIconButton(Icons.remove, () => windowManager.minimize()),
      _titleBarIconButton(Icons.crop_square, () async {
        if (await windowManager.isMaximized()) {
          await windowManager.unmaximize();
        } else {
          await windowManager.maximize();
        }
      }),
      _titleBarIconButton(Icons.close, () => windowManager.close()),
    ];
  }

  Widget _titleBarIconButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 36,
        height: 40,
        child: Icon(icon, size: 16, color: const Color(0xFF555555)),
      ),
    );
  }

  Widget buildContent(int value, String deviceId, String adbPath) {
    if (value == 1) {
      return FeaturePage(deviceId: deviceId);
    } else if (value == 2) {
      return FileManagerPage(deviceId);
    } else if (value == 3) {
      return AndroidLogPage(deviceId: deviceId);
    } else if (value == 4) {
      return const SettingPage();
    } else if (value == 5) {
      return const PlayPage();
    } else if (value == 6) {
      return const AboutPage();
    } else if (value == 7) {
      return const HandbookPage();
    } else {
      return Container();
    }
  }


  Widget _leftItem(String image, String name, int index, MainState state,
      MainNotifier notifier) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 15),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            notifier.selectPage(index);
          },
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: index == state.selectedIndex
                  ? Colors.blue.withValues(alpha: 0.32)
                  : Colors.transparent,
            ),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 15),
            child: Row(
              children: <Widget>[
                SvgPicture.asset(
                  image,
                  width: 23,
                  height: 23,
                ),
                const SizedBox(width: 10),
                Text(name),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }


  Widget devicesView(MainState state, MainNotifier notifier) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          notifier.devicesSelect(context);
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 10),
            Container(
              constraints: const BoxConstraints(
                maxWidth: 150,
              ),
              child: Text(
                state.selectedDevice != null
                    ? "${state.selectedDevice!.brand} ${state.selectedDevice!.model}"
                    : "未连接设备",
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF666666),
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 5),
            const Icon(
              Icons.arrow_drop_down,
              color: Color(0xFF666666),
            ),
            const SizedBox(width: 5),
          ],
        ),
      ),
    );
  }

  /// 侧边栏左下：ADB 命令速查入口
  Widget _buildHandbookEntry(MainState state, MainNotifier notifier) {
    final selected = state.selectedIndex == 7;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => notifier.selectPage(7),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: selected
                  ? const Color(0xFF2563EB).withValues(alpha: 0.18)
                  : Colors.white.withValues(alpha: 0.3),
              border: Border.all(
                color: selected
                    ? const Color(0xFFBFDBFE)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFDBEAFE)),
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    size: 16,
                    color: Color(0xFF2563EB),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '开发者手册',
                        style: TextStyle(
                          color: Color(0xFF1E3A8A),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'ADB 命令速查',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 14,
                  color: selected
                      ? const Color(0xFF2563EB)
                      : const Color(0xFF94A3B8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

