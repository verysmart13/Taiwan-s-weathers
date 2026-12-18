/// App pages: an overview aggregate plus the seven official CWA topics.
enum ExplorerCategory {
  overview('天氣總覽', isOfficialTopic: false),
  forecast('預報'),
  observation('觀測'),
  earthquake('地震海嘯'),
  climate('氣候'),
  warning('天氣警特報'),
  numerical('數值預報'),
  astronomy('天文');

  const ExplorerCategory(this.label, {this.isOfficialTopic = true});

  final String label;

  /// False for the overview, which is an app aggregate, not a CWA topic.
  final bool isOfficialTopic;

  static List<ExplorerCategory> get officialTopics => [
    for (final category in values)
      if (category.isOfficialTopic) category,
  ];
}
