/// Android 版本里程碑
class AndroidMilestone {
  final String version;
  final String? codename;
  final int api;
  final String year;
  final String summary;
  final List<String> highlights;

  const AndroidMilestone({
    required this.version,
    required this.api,
    required this.year,
    required this.summary,
    required this.highlights,
    this.codename,
  });

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final blob = [
      version,
      ?codename,
      'api $api',
      'api$api',
      year,
      summary,
      ...highlights,
    ].join(' ').toLowerCase();
    return blob.contains(q);
  }
}

/// 从早期到最新的代表性里程碑（便于速查，非完整发行注记）
const List<AndroidMilestone> kAndroidMilestones = [
  AndroidMilestone(
    version: '1.0 / 1.1',
    api: 1,
    year: '2008',
    summary: '首个公开商用版本，奠定 Android 基础框架。',
    highlights: ['Android Market 雏形', '基础电话 / 短信 / 浏览器'],
  ),
  AndroidMilestone(
    version: '1.5 Cupcake',
    codename: 'Cupcake',
    api: 3,
    year: '2009',
    summary: '首次引入甜点代号，输入与多媒体能力显著增强。',
    highlights: ['软键盘', '拍摄上传视频', '桌面小部件 Widgets'],
  ),
  AndroidMilestone(
    version: '1.6 Donut',
    codename: 'Donut',
    api: 4,
    year: '2009',
    summary: '更好支持不同屏幕与运营商网络。',
    highlights: ['多分辨率适配', 'CDMA 支持', '文字转语音'],
  ),
  AndroidMilestone(
    version: '2.0 / 2.1 Eclair',
    codename: 'Eclair',
    api: 7,
    year: '2009–2010',
    summary: '导航与多媒体体验升级，多账户体系成型。',
    highlights: ['Google Maps 导航', '多点触控', 'Live Wallpaper'],
  ),
  AndroidMilestone(
    version: '2.2 Froyo',
    codename: 'Froyo',
    api: 8,
    year: '2010',
    summary: '性能与企业/热点能力补齐。',
    highlights: ['JIT 编译', 'USB / Wi‑Fi 热点', '应用安装到 SD'],
  ),
  AndroidMilestone(
    version: '2.3 Gingerbread',
    codename: 'Gingerbread',
    api: 9,
    year: '2010',
    summary: '面向更强游戏与传感，UI 对比度提升。',
    highlights: ['NFC', '陀螺仪等传感器 API', '垃圾回收改进'],
  ),
  AndroidMilestone(
    version: '3.x Honeycomb',
    codename: 'Honeycomb',
    api: 11,
    year: '2011',
    summary: '专为平板设计的大屏 UI 体系。',
    highlights: ['Action Bar', 'Fragment', '硬件加速'],
  ),
  AndroidMilestone(
    version: '4.0 Ice Cream Sandwich',
    codename: 'Ice Cream Sandwich',
    api: 14,
    year: '2011',
    summary: '手机与平板 UI 统一，开启现代 Android 设计。',
    highlights: ['Holo 设计', '人脸解锁', '流量管理'],
  ),
  AndroidMilestone(
    version: '4.1–4.3 Jelly Bean',
    codename: 'Jelly Bean',
    api: 16,
    year: '2012–2013',
    summary: '流畅度与通知中心体验大幅提升（Project Butter）。',
    highlights: ['vsync / 三缓冲', '可扩展通知', 'Google Now'],
  ),
  AndroidMilestone(
    version: '4.4 KitKat',
    codename: 'KitKat',
    api: 19,
    year: '2013',
    summary: '面向低内存设备优化，全景 UI 更沉浸。',
    highlights: ['低内存优化', 'Immersive Mode', '打印框架'],
  ),
  AndroidMilestone(
    version: '5.0 Lollipop',
    codename: 'Lollipop',
    api: 21,
    year: '2014',
    summary: 'Material Design 与 ART 全面登场。',
    highlights: ['Material Design', 'ART 默认', 'Project Volta', '多用户/访客'],
  ),
  AndroidMilestone(
    version: '6.0 Marshmallow',
    codename: 'Marshmallow',
    api: 23,
    year: '2015',
    summary: '运行时权限与耗电治理成为标配。',
    highlights: ['Runtime Permissions', 'Doze / App Standby', '指纹 API'],
  ),
  AndroidMilestone(
    version: '7.0 / 7.1 Nougat',
    codename: 'Nougat',
    api: 24,
    year: '2016',
    summary: '分屏多任务与通知快捷回复。',
    highlights: ['分屏 Multi-Window', '通知直达回复', 'JIT/AOT 混合编译'],
  ),
  AndroidMilestone(
    version: '8.0 / 8.1 Oreo',
    codename: 'Oreo',
    api: 26,
    year: '2017',
    summary: '后台限制与通知渠道规范化。',
    highlights: ['Notification Channels', '后台执行限制', 'Autofill', 'Picture-in-Picture'],
  ),
  AndroidMilestone(
    version: '9 Pie',
    codename: 'Pie',
    api: 28,
    year: '2018',
    summary: '手势导航雏形与智能电量/亮度。',
    highlights: ['手势导航', 'Adaptive Battery / Brightness', 'App Actions'],
  ),
  AndroidMilestone(
    version: '10',
    api: 29,
    year: '2019',
    summary: '取消甜点代号公开命名，强化隐私分区存储。',
    highlights: ['手势导航完善', 'Scoped Storage', '深色主题 Dark Theme', '5G API'],
  ),
  AndroidMilestone(
    version: '11',
    api: 30,
    year: '2020',
    summary: '会话通知与一次性权限，聊天气泡。',
    highlights: ['Bubbles', '一次性权限', '设备控件 / 媒体控件', '无线调试'],
  ),
  AndroidMilestone(
    version: '12 / 12L',
    api: 31,
    year: '2021–2022',
    summary: 'Material You 动态取色，大屏体验加强。',
    highlights: ['Material You', '近似位置权限', '富通知', '12L 大屏优化'],
  ),
  AndroidMilestone(
    version: '13',
    api: 33,
    year: '2022',
    summary: '通知运行时权限与主题色扩展到应用。',
    highlights: ['通知运行时权限', 'Themed App Icons', '照片选择器', '语言按应用设置'],
  ),
  AndroidMilestone(
    version: '14',
    api: 34,
    year: '2023',
    summary: '隐私与前台服务类型进一步收紧。',
    highlights: ['部分截图 / 屏幕共享', '前台服务类型强制', '可预测性返回手势', '地区偏好'],
  ),
  AndroidMilestone(
    version: '15',
    api: 35,
    year: '2024',
    summary: '边缘到边缘与隐私沙盒继续推进。',
    highlights: ['边缘到边缘默认推进', '部分屏幕录制', '应用归档', '卫星通信相关能力'],
  ),
  AndroidMilestone(
    version: '16',
    api: 36,
    year: '2025',
    summary: '新一代平台能力持续演进（以正式发行说明为准）。',
    highlights: ['桌面窗口 / 大屏体验深化', '实时更新与性能相关改进', '开发者预览能力落地'],
  ),
];
