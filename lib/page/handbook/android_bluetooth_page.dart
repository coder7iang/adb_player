import 'package:adb_player/page/handbook/android_bluetooth_data.dart';
import 'package:flutter/material.dart';

/// 安卓蓝牙指南二级页
class AndroidBluetoothPage extends StatefulWidget {
  const AndroidBluetoothPage({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<AndroidBluetoothPage> createState() => _AndroidBluetoothPageState();
}

class _AndroidBluetoothPageState extends State<AndroidBluetoothPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<BluetoothGuideEntry> get _visible =>
      kAndroidBluetoothGuide.where((e) => e.matches(_query)).toList();

  List<_ListItem> get _listItems {
    final entries = _visible;
    final items = <_ListItem>[];
    String? lastGroup;
    for (final e in entries) {
      if (e.group != lastGroup) {
        items.add(_ListItem.header(e.group));
        lastGroup = e.group;
      }
      items.add(_ListItem.entry(e));
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final items = _listItems;
    final count = _visible.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(count),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE4E7EC)),
              ),
              child: items.isEmpty
                  ? const Center(
                      child: Text(
                        '无匹配内容，试试 BLE、GATT、权限、Notify…',
                        style: TextStyle(
                          color: Color(0xFF98A2B3),
                          fontSize: 13,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final item = items[i];
                        if (item.isHeader) {
                          return _GroupHeader(
                            title: item.header!,
                            isFirst: i == 0,
                          );
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _EntryCard(entry: item.entry!),
                        );
                      },
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 24, 16),
      child: Row(
        children: [
          if (widget.onBack != null) ...[
            IconButton(
              tooltip: '返回手册',
              onPressed: widget.onBack,
              icon: const Icon(Icons.arrow_back_rounded),
              color: const Color(0xFF344054),
            ),
            const SizedBox(width: 4),
          ],
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF8FF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFD1E9FF)),
            ),
            child: const Icon(
              Icons.bluetooth_rounded,
              size: 22,
              color: Color(0xFF1570EF),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '安卓蓝牙指南',
                  style: TextStyle(
                    color: Color(0xFF101828),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '共 $count 条要点：概念 / API / 权限 / 实战',
                  style: const TextStyle(
                    color: Color(0xFF667085),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 260,
            height: 40,
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: '搜索 BLE、GATT、权限…',
                hintStyle: const TextStyle(
                  color: Color(0xFF98A2B3),
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 18,
                  color: Color(0xFF98A2B3),
                ),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.3),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE4E7EC)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE4E7EC)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF1570EF)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListItem {
  final String? header;
  final BluetoothGuideEntry? entry;

  const _ListItem.header(this.header) : entry = null;
  const _ListItem.entry(this.entry) : header = null;

  bool get isHeader => header != null;
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.title, required this.isFirst});

  final String title;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(4, isFirst ? 4 : 16, 4, 10),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF344054),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Divider(
              height: 1,
              thickness: 1,
              color: Color(0xFFE4E7EC),
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry});

  final BluetoothGuideEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE4E7EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            entry.title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF101828),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            entry.summary,
            style: const TextStyle(
              fontSize: 12,
              height: 1.45,
              color: Color(0xFF475467),
            ),
          ),
          if (entry.points.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final p in entry.points)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Icon(
                        Icons.circle,
                        size: 5,
                        color: Color(0xFF98A2B3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        p,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: Color(0xFF344054),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
