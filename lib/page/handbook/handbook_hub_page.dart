import 'package:adb_player/page/handbook/android_bluetooth_page.dart';
import 'package:adb_player/page/handbook/android_milestone_page.dart';
import 'package:adb_player/page/handbook/bluetooth_protocol_page.dart';
import 'package:adb_player/page/handbook/google_history_page.dart';
import 'package:adb_player/page/handbook/handbook_page.dart';
import 'package:flutter/material.dart';

/// 开发者手册入口：二级页导航
class HandbookHubPage extends StatefulWidget {
  const HandbookHubPage({super.key});

  @override
  State<HandbookHubPage> createState() => _HandbookHubPageState();
}

enum _HandbookSection {
  hub,
  adbCheatsheet,
  androidMilestone,
  googleHistory,
  androidBluetooth,
  bluetoothProtocol,
}

class _HandbookHubPageState extends State<HandbookHubPage> {
  _HandbookSection _section = _HandbookSection.hub;

  void _open(_HandbookSection section) => setState(() => _section = section);

  void _back() => setState(() => _section = _HandbookSection.hub);

  @override
  Widget build(BuildContext context) {
    switch (_section) {
      case _HandbookSection.adbCheatsheet:
        return HandbookPage(onBack: _back);
      case _HandbookSection.androidMilestone:
        return AndroidMilestonePage(onBack: _back);
      case _HandbookSection.googleHistory:
        return GoogleHistoryPage(onBack: _back);
      case _HandbookSection.androidBluetooth:
        return AndroidBluetoothPage(onBack: _back);
      case _HandbookSection.bluetoothProtocol:
        return BluetoothProtocolPage(onBack: _back);
      case _HandbookSection.hub:
        return _HubBody(onOpen: _open);
    }
  }
}

class _HubBody extends StatelessWidget {
  const _HubBody({required this.onOpen});

  final void Function(_HandbookSection section) onOpen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFDBEAFE)),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  size: 22,
                  color: Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '开发者手册',
                      style: TextStyle(
                        color: Color(0xFF101828),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '选择下方专题进入二级页',
                      style: TextStyle(
                        color: Color(0xFF667085),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 720;
                final cards = [
                  _HubCard(
                    icon: Icons.terminal_rounded,
                    iconColor: const Color(0xFF2563EB),
                    iconBg: const Color(0xFFEFF6FF),
                    iconBorder: const Color(0xFFDBEAFE),
                    title: 'ADB 命令速查',
                    subtitle: '常用 adb / shell 命令，点击即可复制',
                    onTap: () => onOpen(_HandbookSection.adbCheatsheet),
                  ),
                  _HubCard(
                    icon: Icons.timeline_rounded,
                    iconColor: const Color(0xFF7C3AED),
                    iconBg: const Color(0xFFF5F3FF),
                    iconBorder: const Color(0xFFE9D5FF),
                    title: '安卓里程碑',
                    subtitle: 'Android 版本、API Level 与关键特性时间线',
                    onTap: () => onOpen(_HandbookSection.androidMilestone),
                  ),
                  _HubCard(
                    icon: Icons.public_rounded,
                    iconColor: const Color(0xFF039855),
                    iconBg: const Color(0xFFECFDF3),
                    iconBorder: const Color(0xFFD1FADF),
                    title: 'Google 发展史',
                    subtitle: '从搜索引擎到 Android / AI 的关键时间节点',
                    onTap: () => onOpen(_HandbookSection.googleHistory),
                  ),
                  _HubCard(
                    icon: Icons.bluetooth_rounded,
                    iconColor: const Color(0xFF1570EF),
                    iconBg: const Color(0xFFEFF8FF),
                    iconBorder: const Color(0xFFD1E9FF),
                    title: '安卓蓝牙指南',
                    subtitle: '经典蓝牙 / BLE、GATT、权限与实战要点',
                    onTap: () => onOpen(_HandbookSection.androidBluetooth),
                  ),
                  _HubCard(
                    icon: Icons.hub_outlined,
                    iconColor: const Color(0xFF1570EF),
                    iconBg: const Color(0xFFEFF8FF),
                    iconBorder: const Color(0xFFD1E9FF),
                    title: '蓝牙协议速查',
                    subtitle: 'UUID / ATT Opcode / CCCD / Profile，点击复制',
                    onTap: () => onOpen(_HandbookSection.bluetoothProtocol),
                  ),
                ];
                if (wide) {
                  return Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    children: [
                      for (final card in cards)
                        SizedBox(
                          width: (constraints.maxWidth - 16) / 2,
                          child: card,
                        ),
                    ],
                  );
                }
                return ListView.separated(
                  itemCount: cards.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => cards[i],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _HubCard extends StatelessWidget {
  const _HubCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.iconBorder,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Color iconBorder;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE4E7EC)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: iconBorder),
                ),
                child: Icon(icon, size: 24, color: iconColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF101828),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: Color(0xFF667085),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF98A2B3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
