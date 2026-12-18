/// 设备 OAID 查询结果（纯 ADB 方案）
class OaidResult {
  /// 查到的 OAID，空字符串表示纯 ADB 未能获取到
  final String oaid;

  /// 是否已开启「限制广告跟踪」
  final bool isLimitAdTracking;

  /// 命中的查询来源说明
  final String source;

  /// 当前设备描述（厂商 + 型号），用于未命中时的提示
  final String deviceDesc;

  const OaidResult({
    this.oaid = '',
    this.isLimitAdTracking = false,
    this.source = '',
    this.deviceDesc = '',
  });

  bool get isSuccess => oaid.isNotEmpty;
}
