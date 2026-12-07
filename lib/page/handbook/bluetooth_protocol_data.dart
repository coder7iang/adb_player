/// 蓝牙协议速查条目（字段/常量可复制）
class BluetoothProtocolEntry {
  final String group;
  final String title;
  final String? description;
  final String value;

  const BluetoothProtocolEntry({
    required this.group,
    required this.title,
    required this.value,
    this.description,
  });

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return group.toLowerCase().contains(q) ||
        title.toLowerCase().contains(q) ||
        (description?.toLowerCase().contains(q) ?? false) ||
        value.toLowerCase().contains(q);
  }
}

const List<BluetoothProtocolEntry> kBluetoothProtocolEntries = [
  // ── 地址与角色 ──
  BluetoothProtocolEntry(
    group: '地址与角色',
    title: 'Public Device Address',
    description: '厂家分配的公开地址',
    value: 'Public',
  ),
  BluetoothProtocolEntry(
    group: '地址与角色',
    title: 'Random Static Address',
    description: '随机静态地址，上电可不变',
    value: 'Random Static',
  ),
  BluetoothProtocolEntry(
    group: '地址与角色',
    title: 'Resolvable Private Address (RPA)',
    description: '可解析私有地址，配合 IRK',
    value: 'RPA',
  ),
  BluetoothProtocolEntry(
    group: '地址与角色',
    title: 'GAP Central',
    description: '中心设备：扫描并发起连接',
    value: 'Central',
  ),
  BluetoothProtocolEntry(
    group: '地址与角色',
    title: 'GAP Peripheral',
    description: '外围设备：广播并接受连接',
    value: 'Peripheral',
  ),

  // ── 广播 AD Type ──
  BluetoothProtocolEntry(
    group: '广播 AD Type',
    title: 'Flags',
    description: 'LE 通用/受限发现等标志',
    value: '0x01',
  ),
  BluetoothProtocolEntry(
    group: '广播 AD Type',
    title: 'Incomplete List of 16-bit Service UUIDs',
    value: '0x02',
  ),
  BluetoothProtocolEntry(
    group: '广播 AD Type',
    title: 'Complete List of 16-bit Service UUIDs',
    value: '0x03',
  ),
  BluetoothProtocolEntry(
    group: '广播 AD Type',
    title: 'Incomplete List of 128-bit Service UUIDs',
    value: '0x06',
  ),
  BluetoothProtocolEntry(
    group: '广播 AD Type',
    title: 'Complete List of 128-bit Service UUIDs',
    value: '0x07',
  ),
  BluetoothProtocolEntry(
    group: '广播 AD Type',
    title: 'Shortened Local Name',
    value: '0x08',
  ),
  BluetoothProtocolEntry(
    group: '广播 AD Type',
    title: 'Complete Local Name',
    value: '0x09',
  ),
  BluetoothProtocolEntry(
    group: '广播 AD Type',
    title: 'Tx Power Level',
    value: '0x0A',
  ),
  BluetoothProtocolEntry(
    group: '广播 AD Type',
    title: 'Manufacturer Specific Data',
    description: '厂商自定义数据，前 2 字节为 Company ID',
    value: '0xFF',
  ),
  BluetoothProtocolEntry(
    group: '广播 AD Type',
    title: 'Service Data — 16-bit UUID',
    value: '0x16',
  ),
  BluetoothProtocolEntry(
    group: '广播 AD Type',
    title: 'Appearance',
    value: '0x19',
  ),

  // ── PDU / 广播类型 ──
  BluetoothProtocolEntry(
    group: '广播 PDU',
    title: 'ADV_IND',
    description: '可连接可扫描的无向广播',
    value: 'ADV_IND (0x0)',
  ),
  BluetoothProtocolEntry(
    group: '广播 PDU',
    title: 'ADV_DIRECT_IND',
    description: '定向可连接广播',
    value: 'ADV_DIRECT_IND (0x1)',
  ),
  BluetoothProtocolEntry(
    group: '广播 PDU',
    title: 'ADV_NONCONN_IND',
    description: '不可连接不可扫描',
    value: 'ADV_NONCONN_IND (0x2)',
  ),
  BluetoothProtocolEntry(
    group: '广播 PDU',
    title: 'SCAN_REQ / SCAN_RSP',
    description: '主动扫描请求与响应',
    value: 'SCAN_REQ / SCAN_RSP',
  ),
  BluetoothProtocolEntry(
    group: '广播 PDU',
    title: 'CONNECT_IND (旧称 CONNECT_REQ)',
    description: '发起连接',
    value: 'CONNECT_IND',
  ),
  BluetoothProtocolEntry(
    group: '广播 PDU',
    title: 'ADV_SCAN_IND',
    description: '可扫描不可连接',
    value: 'ADV_SCAN_IND (0x6)',
  ),

  // ── ATT Opcode ──
  BluetoothProtocolEntry(
    group: 'ATT Opcode',
    title: 'Error Response',
    value: '0x01',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Opcode',
    title: 'Exchange MTU Request / Response',
    value: '0x02 / 0x03',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Opcode',
    title: 'Find Information Request / Response',
    value: '0x04 / 0x05',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Opcode',
    title: 'Read By Type Request / Response',
    value: '0x08 / 0x09',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Opcode',
    title: 'Read Request / Response',
    value: '0x0A / 0x0B',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Opcode',
    title: 'Read Blob Request / Response',
    description: '长读取',
    value: '0x0C / 0x0D',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Opcode',
    title: 'Read By Group Type Request / Response',
    description: '常用于发现主服务',
    value: '0x10 / 0x11',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Opcode',
    title: 'Write Request / Response',
    value: '0x12 / 0x13',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Opcode',
    title: 'Write Command',
    description: '无响应写入',
    value: '0x52',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Opcode',
    title: 'Handle Value Notification',
    value: '0x1B',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Opcode',
    title: 'Handle Value Indication / Confirm',
    value: '0x1D / 0x1E',
  ),

  // ── GATT 属性 / CCCD ──
  BluetoothProtocolEntry(
    group: 'GATT / CCCD',
    title: 'Primary Service',
    value: '0x2800',
  ),
  BluetoothProtocolEntry(
    group: 'GATT / CCCD',
    title: 'Secondary Service',
    value: '0x2801',
  ),
  BluetoothProtocolEntry(
    group: 'GATT / CCCD',
    title: 'Include',
    value: '0x2802',
  ),
  BluetoothProtocolEntry(
    group: 'GATT / CCCD',
    title: 'Characteristic Declaration',
    value: '0x2803',
  ),
  BluetoothProtocolEntry(
    group: 'GATT / CCCD',
    title: 'Client Characteristic Configuration (CCCD)',
    description: '订阅 Notify/Indicate 必写',
    value: '0x2902',
  ),
  BluetoothProtocolEntry(
    group: 'GATT / CCCD',
    title: 'CCCD: 关闭通知',
    value: '0x0000',
  ),
  BluetoothProtocolEntry(
    group: 'GATT / CCCD',
    title: 'CCCD: 启用 Notification',
    description: '小端写入字节通常为 01 00',
    value: '0x0001',
  ),
  BluetoothProtocolEntry(
    group: 'GATT / CCCD',
    title: 'CCCD: 启用 Indication',
    description: '小端写入字节通常为 02 00',
    value: '0x0002',
  ),
  BluetoothProtocolEntry(
    group: 'GATT / CCCD',
    title: 'Characteristic User Description',
    value: '0x2901',
  ),

  // ── Characteristic Properties ──
  BluetoothProtocolEntry(
    group: 'Characteristic Properties',
    title: 'Broadcast',
    value: '0x01',
  ),
  BluetoothProtocolEntry(
    group: 'Characteristic Properties',
    title: 'Read',
    value: '0x02',
  ),
  BluetoothProtocolEntry(
    group: 'Characteristic Properties',
    title: 'Write Without Response',
    value: '0x04',
  ),
  BluetoothProtocolEntry(
    group: 'Characteristic Properties',
    title: 'Write',
    value: '0x08',
  ),
  BluetoothProtocolEntry(
    group: 'Characteristic Properties',
    title: 'Notify',
    value: '0x10',
  ),
  BluetoothProtocolEntry(
    group: 'Characteristic Properties',
    title: 'Indicate',
    value: '0x20',
  ),
  BluetoothProtocolEntry(
    group: 'Characteristic Properties',
    title: 'Authenticated Signed Writes',
    value: '0x40',
  ),
  BluetoothProtocolEntry(
    group: 'Characteristic Properties',
    title: 'Extended Properties',
    value: '0x80',
  ),

  // ── 标准 Service UUID ──
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Generic Access',
    value: '0x1800',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Generic Attribute',
    value: '0x1801',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Immediate Alert',
    value: '0x1802',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Link Loss',
    value: '0x1803',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Tx Power',
    value: '0x1804',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Current Time',
    value: '0x1805',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Reference Time Update',
    value: '0x1806',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Next DST Change',
    value: '0x1807',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Glucose',
    value: '0x1808',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Health Thermometer',
    value: '0x1809',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Device Information',
    value: '0x180A',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Heart Rate',
    value: '0x180D',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Battery Service',
    value: '0x180F',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Blood Pressure',
    value: '0x1810',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Alert Notification',
    value: '0x1811',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Human Interface Device (HID)',
    value: '0x1812',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Scan Parameters',
    value: '0x1813',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Running Speed and Cadence',
    value: '0x1814',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Cycling Speed and Cadence',
    value: '0x1816',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Cycling Power',
    value: '0x1818',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Location and Navigation',
    value: '0x1819',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Environmental Sensing',
    value: '0x181A',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Body Composition',
    value: '0x181B',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'User Data',
    value: '0x181C',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Weight Scale',
    value: '0x181D',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Bond Management',
    value: '0x181E',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Continuous Glucose Monitoring',
    value: '0x181F',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Internet Protocol Support',
    value: '0x1820',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Indoor Positioning',
    value: '0x1821',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Pulse Oximeter',
    value: '0x1822',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'HTTP Proxy',
    value: '0x1823',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Object Transfer',
    value: '0x1825',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Fitness Machine',
    value: '0x1826',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Mesh Provisioning',
    value: '0x1827',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Mesh Proxy',
    value: '0x1828',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Reconnection Configuration',
    value: '0x1829',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Insulin Delivery',
    value: '0x183A',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Binary Sensor',
    value: '0x183B',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Emergency Configuration',
    value: '0x183C',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Physical Activity Monitor',
    value: '0x183E',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Audio Input Control',
    value: '0x1843',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Volume Control',
    value: '0x1844',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Volume Offset Control',
    value: '0x1845',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Coordinated Set Identification',
    value: '0x1846',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Media Control',
    value: '0x1848',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Generic Telephone Bearer',
    value: '0x184C',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Microphone Control',
    value: '0x184D',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Audio Stream Control',
    value: '0x184E',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Broadcast Audio Scan',
    value: '0x184F',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Published Audio Capabilities',
    value: '0x1850',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Basic Audio Announcement',
    value: '0x1851',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Broadcast Audio Announcement',
    value: '0x1852',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Common Audio',
    value: '0x1853',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Hearing Access',
    value: '0x1854',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Telephony and Media Audio',
    value: '0x1855',
  ),
  BluetoothProtocolEntry(
    group: '标准 Service UUID',
    title: 'Public Broadcast Announcement',
    value: '0x1856',
  ),

  // ── 常用 Characteristic UUID ──
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Device Name',
    value: '0x2A00',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Appearance',
    value: '0x2A01',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Peripheral Preferred Connection Parameters',
    value: '0x2A04',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Service Changed',
    value: '0x2A05',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Battery Level',
    value: '0x2A19',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'System ID',
    value: '0x2A23',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Model Number String',
    value: '0x2A24',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Serial Number String',
    value: '0x2A25',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Firmware Revision String',
    value: '0x2A26',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Hardware Revision String',
    value: '0x2A27',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Software Revision String',
    value: '0x2A28',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Manufacturer Name String',
    value: '0x2A29',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Heart Rate Measurement',
    value: '0x2A37',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Body Sensor Location',
    value: '0x2A38',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Heart Rate Control Point',
    value: '0x2A39',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Temperature Measurement',
    value: '0x2A1C',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Blood Pressure Measurement',
    value: '0x2A35',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Glucose Measurement',
    value: '0x2A18',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'CSC Measurement',
    value: '0x2A5B',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'RSC Measurement',
    value: '0x2A53',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'HID Information',
    value: '0x2A4A',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Report Map',
    value: '0x2A4B',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'HID Control Point',
    value: '0x2A4C',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Report',
    value: '0x2A4D',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Protocol Mode',
    value: '0x2A4E',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'Scan Interval Window',
    value: '0x2A4F',
  ),
  BluetoothProtocolEntry(
    group: '常用 Characteristic UUID',
    title: 'PnP ID',
    value: '0x2A50',
  ),

  // ── ATT Error Code ──
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Invalid Handle',
    value: '0x01',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Read Not Permitted',
    value: '0x02',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Write Not Permitted',
    value: '0x03',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Invalid PDU',
    value: '0x04',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Insufficient Authentication',
    value: '0x05',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Request Not Supported',
    value: '0x06',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Invalid Offset',
    value: '0x07',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Insufficient Authorization',
    value: '0x08',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Prepare Queue Full',
    value: '0x09',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Attribute Not Found',
    value: '0x0A',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Attribute Not Long',
    value: '0x0B',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Insufficient Encryption Key Size',
    value: '0x0C',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Invalid Attribute Value Length',
    value: '0x0D',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Unlikely Error',
    value: '0x0E',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Insufficient Encryption',
    value: '0x0F',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Unsupported Group Type',
    value: '0x10',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Insufficient Resources',
    value: '0x11',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Database Out Of Sync',
    value: '0x12',
  ),
  BluetoothProtocolEntry(
    group: 'ATT Error Code',
    title: 'Value Not Allowed',
    value: '0x13',
  ),

  // ── HCI / 连接参数 ──
  BluetoothProtocolEntry(
    group: '连接参数',
    title: '默认 ATT MTU',
    description: '未交换前默认 23；有效 payload 常按 MTU-3',
    value: '23',
  ),
  BluetoothProtocolEntry(
    group: '连接参数',
    title: '常用请求 MTU',
    description: 'Android requestMtu 常见取值',
    value: '517',
  ),
  BluetoothProtocolEntry(
    group: '连接参数',
    title: 'Connection Interval 单位',
    description: '1.25 ms 为单位',
    value: '1.25 ms',
  ),
  BluetoothProtocolEntry(
    group: '连接参数',
    title: 'Supervision Timeout 单位',
    description: '10 ms 为单位',
    value: '10 ms',
  ),
  BluetoothProtocolEntry(
    group: '连接参数',
    title: 'Slave Latency',
    description: '从设备可跳过的连接事件数',
    value: 'slaveLatency',
  ),

  // ── 经典蓝牙 Profile ──
  BluetoothProtocolEntry(
    group: '经典蓝牙 Profile',
    title: 'A2DP',
    description: '高级音频分发（音乐）',
    value: 'A2DP',
  ),
  BluetoothProtocolEntry(
    group: '经典蓝牙 Profile',
    title: 'AVRCP',
    description: '音视频遥控',
    value: 'AVRCP',
  ),
  BluetoothProtocolEntry(
    group: '经典蓝牙 Profile',
    title: 'HFP',
    description: '免提通话',
    value: 'HFP',
  ),
  BluetoothProtocolEntry(
    group: '经典蓝牙 Profile',
    title: 'HSP',
    description: '耳机配置文件',
    value: 'HSP',
  ),
  BluetoothProtocolEntry(
    group: '经典蓝牙 Profile',
    title: 'SPP',
    description: '串口透传，常见 UUID 如下',
    value: '00001101-0000-1000-8000-00805F9B34FB',
  ),
  BluetoothProtocolEntry(
    group: '经典蓝牙 Profile',
    title: 'HID',
    description: '人机接口设备',
    value: 'HID',
  ),
  BluetoothProtocolEntry(
    group: '经典蓝牙 Profile',
    title: 'PBAP',
    description: '电话簿访问',
    value: 'PBAP',
  ),
  BluetoothProtocolEntry(
    group: '经典蓝牙 Profile',
    title: 'MAP',
    description: '消息访问',
    value: 'MAP',
  ),

  // ── Base UUID ──
  BluetoothProtocolEntry(
    group: 'UUID 规则',
    title: 'Bluetooth Base UUID',
    description: '16/32-bit UUID 展开用',
    value: '00000000-0000-1000-8000-00805F9B34FB',
  ),
  BluetoothProtocolEntry(
    group: 'UUID 规则',
    title: '16-bit 展开示例（Battery 0x180F）',
    value: '0000180F-0000-1000-8000-00805F9B34FB',
  ),
];
