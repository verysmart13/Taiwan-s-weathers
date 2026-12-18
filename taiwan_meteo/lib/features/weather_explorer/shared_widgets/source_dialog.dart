import 'package:flutter/material.dart';

import '../app/data_state.dart';
import '../domain/dataset_catalog.dart';
import '../domain/taiwan_time.dart';
import 'official_link.dart';
import 'theme.dart';

/// Source details for one section: dataset, mode, data time and fetch time
/// are shown separately. Never contains an Authorization value.
Future<void> showSourceDialog(
  BuildContext context, {
  required CwaDatasetInfo dataset,
  required DataOrigin origin,
  String? dataTime,
  DateTime? fetchedAt,
}) {
  final isDemo = origin == DataOrigin.demo;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('資料來源'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${dataset.id}　${dataset.name}'),
            const SizedBox(height: Gap.s),
            Text(
              isDemo ? '資料模式：示範資料（非即時資訊）' : '資料模式：氣象署API資料',
              key: const ValueKey('source-mode'),
            ),
            if (dataTime != null) ...[
              const SizedBox(height: Gap.xs),
              Text('資料時間：$dataTime'),
            ],
            if (!isDemo && fetchedAt != null) ...[
              const SizedBox(height: Gap.xs),
              Text('App 取得時間：${formatTaiwanFullDateTime(fetchedAt)}'),
            ],
            const SizedBox(height: Gap.xs),
            const Text('所有時間為 UTC+8'),
            const SizedBox(height: Gap.l),
            OfficialLink(url: dataset.landingUrl, label: '官方資料頁（不含授權碼）'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('關閉'),
        ),
      ],
    ),
  );
}
