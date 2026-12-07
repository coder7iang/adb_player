/// 安卓蓝牙指南条目
class BluetoothGuideEntry {
  final String group;
  final String title;
  final String summary;
  final List<String> points;

  const BluetoothGuideEntry({
    required this.group,
    required this.title,
    required this.summary,
    this.points = const [],
  });

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final blob = [group, title, summary, ...points].join(' ').toLowerCase();
    return blob.contains(q);
  }
}

/// 经典蓝牙 / BLE / Android API / 权限与常见坑
const List<BluetoothGuideEntry> kAndroidBluetoothGuide = [
  // ── 基础概念 ──
  BluetoothGuideEntry(
    group: '基础概念',
    title: '经典蓝牙 vs BLE',
    summary: '经典蓝牙偏音频/串口大数据量；BLE（低功耗蓝牙）偏传感器、可穿戴、间歇小包通信。',
    points: [
      '经典蓝牙：BR/EDR，常见 A2DP、HFP、SPP',
      'BLE：Bluetooth Low Energy，GATT 为主',
      '同一芯片可双模，但协议栈与 API 路径不同',
    ],
  ),
  BluetoothGuideEntry(
    group: '基础概念',
    title: 'GAP / GATT / ATT',
    summary: 'BLE 开发里最常碰到的三层概念：发现设备、组织服务、真正读写特征值。',
    points: [
      'GAP：广播、扫描、连接角色（Central / Peripheral）',
      'GATT：Service → Characteristic → Descriptor 树形结构',
      'ATT：底层属性协议，UUID 标识属性',
    ],
  ),
  BluetoothGuideEntry(
    group: '基础概念',
    title: 'UUID 与常用服务',
    summary: '16-bit 短 UUID 属于蓝牙 SIG 标准；128-bit 多为厂商自定义。',
    points: [
      '标准示例：Battery 0x180F、Device Info 0x180A、Heart Rate 0x180D',
      '自定义服务常用完整 128-bit UUID',
      'Characteristic 属性：Read / Write / Notify / Indicate',
    ],
  ),

  // ── Android 角色与 API ──
  BluetoothGuideEntry(
    group: 'Android API',
    title: 'Central 主端（手机扫连）',
    summary: 'App 作为 Central：扫描广播 → 连接 → 发现服务 → 读写/订阅通知。',
    points: [
      'BluetoothLeScanner.startScan / stopScan',
      'BluetoothDevice.connectGatt',
      'BluetoothGattCallback 处理连接与数据回调',
    ],
  ),
  BluetoothGuideEntry(
    group: 'Android API',
    title: 'Peripheral 从端（手机被连）',
    summary: 'App 作为 Peripheral：开广播、暴露 GATT Server，被手表/其他中心设备连接。',
    points: [
      'BluetoothLeAdvertiser',
      'BluetoothGattServer / BluetoothGattServerCallback',
      '注意部分机型对后台广播限制更严',
    ],
  ),
  BluetoothGuideEntry(
    group: 'Android API',
    title: '经典蓝牙常用入口',
    summary: '音频、SPP 等仍走经典蓝牙 API，与 BLE Scanner/Gatt 不是同一套。',
    points: [
      'BluetoothAdapter、BluetoothDevice',
      'BluetoothSocket（RFCOMM / SPP）',
      '配对：createBond / 系统设置配对',
    ],
  ),
  BluetoothGuideEntry(
    group: 'Android API',
    title: '关键回调线程注意',
    summary: 'GATT 回调多在 Binder 线程，更新 UI 必须切主线程；写操作通常要串行。',
    points: [
      '写 Characteristic 后等回调再写下一个',
      'enableNotification 需写 CCCD（0x2902）',
      '连接后建议 requestMtu 提高吞吐（注意兼容）',
    ],
  ),

  // ── 权限与系统策略 ──
  BluetoothGuideEntry(
    group: '权限与系统',
    title: '权限演进（务必按 targetSdk 处理）',
    summary: 'Android 6 起定位与扫描绑定；12+ 拆分蓝牙运行时权限，行为变化大。',
    points: [
      'Android 6–11：扫描常需定位权限 + 定位开关',
      'Android 12+：BLUETOOTH_SCAN / CONNECT / ADVERTISE',
      '仅连已知设备可声明 neverForLocation 减少定位要求（需满足条件）',
    ],
  ),
  BluetoothGuideEntry(
    group: '权限与系统',
    title: '扫描结果「看不到设备」',
    summary: '多数不是协议问题，而是权限、过滤、系统开关或厂商省电策略。',
    points: [
      '检查蓝牙开关、定位开关（老系统）',
      'ScanFilter / 服务 UUID 过滤是否过严',
      '后台扫描受限，前台服务 / CompanionDevice 可改善体验',
    ],
  ),
  BluetoothGuideEntry(
    group: '权限与系统',
    title: '配对、绑定与加密',
    summary: 'BLE 可先连接后按需配对；经典蓝牙耳机等通常需系统级配对。',
    points: [
      'Bonded ≠ 已建立 GATT 连接',
      '部分特征值要求加密后才能读',
      '取消配对在设置中操作，App 能力有限',
    ],
  ),

  // ── 实战要点 ──
  BluetoothGuideEntry(
    group: '实战要点',
    title: '连接稳定性',
    summary: '真机环境干扰多，超时、重连、缓存刷新是日常必备。',
    points: [
      '断线重连做退避，避免狂扫狂连',
      '服务发现失败可 refresh / 重连',
      '注意手机省电杀死后台导致断链',
    ],
  ),
  BluetoothGuideEntry(
    group: '实战要点',
    title: 'Notify 订阅流程',
    summary: '只 setCharacteristicNotification 不够，通常还要写 Client Characteristic Config。',
    points: [
      'setCharacteristicNotification(true)',
      '写 descriptor 0x2902 为 0x0100（notify）或 0x0200（indicate）',
      '等 descriptor 写成功回调后再依赖数据流',
    ],
  ),
  BluetoothGuideEntry(
    group: '实战要点',
    title: 'MTU / 连接参数 / 吞吐',
    summary: '默认 ATT MTU 较小，大数据分包；亦可请求更高连接优先级（视系统允许）。',
    points: [
      'requestMtu(517) 等（最终以协商结果为准）',
      'requestConnectionPriority 影响延迟与耗电',
      '写长数据需按 MTU-3 分包（ATT）',
    ],
  ),
  BluetoothGuideEntry(
    group: '实战要点',
    title: '调试手段',
    summary: '软硬件结合：系统蓝牙日志、nRF Connect、adb 抓取引擎信息。',
    points: [
      '用 nRF Connect 先验证外设 GATT 是否正常',
      '开发者选项开启蓝牙 HCI / 详细日志（视机型）',
      '对比「系统能搜到但 App 搜不到」排查权限与过滤',
    ],
  ),

  // ── 版本相关 ──
  BluetoothGuideEntry(
    group: '版本相关',
    title: 'Android 12（API 31）蓝牙权限',
    summary: '运行时蓝牙权限独立，清单声明与动态申请都要齐。',
    points: [
      'BLUETOOTH_SCAN、BLUETOOTH_CONNECT',
      '广播端还要 BLUETOOTH_ADVERTISE',
      '旧 BLUETOOTH / BLUETOOTH_ADMIN 对低版本仍可能需要',
    ],
  ),
  BluetoothGuideEntry(
    group: '版本相关',
    title: 'Companion Device Manager',
    summary: '适合「绑定一只设备」场景，可简化后续扫描授权体验。',
    points: [
      '系统 UI 帮用户选设备',
      '适合手表、耳机、专用外设',
      '与普通任意扫描权限模型互补',
    ],
  ),
];
