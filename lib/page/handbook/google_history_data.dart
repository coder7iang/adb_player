/// Google 发展史节点
class GoogleHistoryEvent {
  final String year;
  final String title;
  final String summary;
  final List<String> tags;

  const GoogleHistoryEvent({
    required this.year,
    required this.title,
    required this.summary,
    this.tags = const [],
  });

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final blob = [year, title, summary, ...tags].join(' ').toLowerCase();
    return blob.contains(q);
  }
}

/// 代表性节点（速查向，非完整编年史）
const List<GoogleHistoryEvent> kGoogleHistoryEvents = [
  GoogleHistoryEvent(
    year: '1996',
    title: 'BackRub 起步',
    summary: '拉里·佩奇与谢尔盖·布林在斯坦福开始研究网页链接分析，项目名 BackRub。',
    tags: ['斯坦福', '搜索', 'PageRank 雏形'],
  ),
  GoogleHistoryEvent(
    year: '1997',
    title: 'Google.com 域名注册',
    summary: 'google.com 注册启用，「Googol」谐音指向超大数量级信息检索。',
    tags: ['域名'],
  ),
  GoogleHistoryEvent(
    year: '1998',
    title: 'Google Inc. 成立',
    summary: '公司在加州正式成立，车库创业故事成为科技圈经典叙事。',
    tags: ['创业', '搜索引擎'],
  ),
  GoogleHistoryEvent(
    year: '2000',
    title: 'AdWords 上线',
    summary: '关键字广告体系起步，日后成为核心营收引擎。',
    tags: ['广告', '商业化'],
  ),
  GoogleHistoryEvent(
    year: '2004',
    title: 'IPO 上市',
    summary: 'Google 公开上市，同期推动 Gmail 等产品定义「海量免费」体验。',
    tags: ['IPO', 'Gmail'],
  ),
  GoogleHistoryEvent(
    year: '2005',
    title: '收购 Android',
    summary: '收购 Android Inc.，为移动操作系统布局埋下伏笔。',
    tags: ['Android', '并购'],
  ),
  GoogleHistoryEvent(
    year: '2006',
    title: '收购 YouTube',
    summary: '视频成为互联网主流量形态之一，Google 拿下关键内容入口。',
    tags: ['YouTube', '视频'],
  ),
  GoogleHistoryEvent(
    year: '2007–2008',
    title: 'Android / 开放手机联盟',
    summary: '公开 Android，联合厂商推动开放手机生态；2008 年首款 Android 手机上市。',
    tags: ['Android', 'OHA', '移动'],
  ),
  GoogleHistoryEvent(
    year: '2008',
    title: 'Chrome 浏览器发布',
    summary: '自研浏览器切入桌面入口，随后带动 Chromium / V8 生态。',
    tags: ['Chrome', '浏览器'],
  ),
  GoogleHistoryEvent(
    year: '2010',
    title: 'Nexus 与移动品牌化',
    summary: 'Nexus 系列强化「纯净 Android」参考机思路，影响后续 Pixel 路线。',
    tags: ['Nexus', '硬件'],
  ),
  GoogleHistoryEvent(
    year: '2011',
    title: '收购 Motorola Mobility',
    summary: '大手笔硬件与专利布局，后将多数业务出售，专利组合仍影响行业。',
    tags: ['摩托罗拉', '专利'],
  ),
  GoogleHistoryEvent(
    year: '2012',
    title: 'Google Now / 知识图谱时代',
    summary: '搜索从「十个蓝链」走向实体理解与主动卡片助手体验。',
    tags: ['搜索', '知识图谱'],
  ),
  GoogleHistoryEvent(
    year: '2015',
    title: 'Alphabet 重组',
    summary: '成立 Alphabet，Google 成为旗下核心业务公司，独立「登月亮」项目。',
    tags: ['Alphabet', '组织架构'],
  ),
  GoogleHistoryEvent(
    year: '2016',
    title: 'Pixel 与 Assistant',
    summary: '自有品牌 Pixel 亮相，Google Assistant 推动语音与 AI 助手竞争。',
    tags: ['Pixel', 'Assistant', 'AI'],
  ),
  GoogleHistoryEvent(
    year: '2017',
    title: 'Kotlin 一等支持 / AI 加码',
    summary: 'Android 官方力挺 Kotlin；同时在翻译、拍照、数据中心 AI 持续投入。',
    tags: ['Kotlin', 'Android', 'AI'],
  ),
  GoogleHistoryEvent(
    year: '2018–2019',
    title: 'Flutter / 多平台布局',
    summary: 'Flutter 走向主流跨端方案；同时强化隐私、云与协作套件。',
    tags: ['Flutter', '跨端'],
  ),
  GoogleHistoryEvent(
    year: '2020',
    title: '远程时代的 Workspace',
    summary: '疫情推动 Meet、Docs 等协作产品成为默认办公基础设施之一。',
    tags: ['Workspace', '协作'],
  ),
  GoogleHistoryEvent(
    year: '2021–2022',
    title: 'Material You 与折叠/大屏',
    summary: 'Android 12 Material You 动态设计语言；持续押注大屏与可折叠形态。',
    tags: ['Material You', 'Android 12'],
  ),
  GoogleHistoryEvent(
    year: '2023',
    title: '生成式 AI 全面嵌入',
    summary: 'Bard / Gemini 路线与 Search Generative Experience 等，把大模型推进搜索与生产力。',
    tags: ['Gemini', '生成式 AI', '搜索'],
  ),
  GoogleHistoryEvent(
    year: '2024–2025',
    title: 'Gemini 时代深化',
    summary: 'Gemini 融入 Android、Chrome、Workspace 等；AI 成为产品主叙事之一。',
    tags: ['Gemini', 'Android', 'AI'],
  ),
];
