import 'package:flutter/material.dart';

import '../../../api/api.dart';
import '../app/data_state.dart';
import '../domain/dataset_catalog.dart';
import '../domain/taiwan_time.dart';
import 'dialog_trigger_button.dart';
import 'source_dialog.dart';
import 'theme.dart';

/// Small amber/mint tag that labels demo versus live data.
class OriginTag extends StatelessWidget {
  const OriginTag({super.key, required this.origin});

  final DataOrigin origin;

  @override
  Widget build(BuildContext context) {
    final demo = origin == DataOrigin.demo;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: demo ? AppColors.amberSurface : AppColors.mint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        demo ? '示範資料' : '氣象署API資料',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: demo ? AppColors.amberText : AppColors.teal,
        ),
      ),
    );
  }
}

/// Card for one dataset section with independent loading / error / empty /
/// stale handling. Empty is only shown for a successful result.
class SectionCard<T> extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.dataset,
    required this.state,
    required this.origin,
    required this.builder,
    this.isEmpty,
    this.emptyText = '這個範圍沒有資料',
    this.dataTime,
    this.onRetry,
    this.onOpenSettings,
    this.dark = false,
  });

  final String title;
  final CwaDatasetInfo dataset;
  final DataState<T> state;
  final DataOrigin origin;
  final Widget Function(BuildContext context, T data) builder;
  final bool Function(T data)? isEmpty;
  final String emptyText;
  final String? Function(T data)? dataTime;
  final VoidCallback? onRetry;
  final VoidCallback? onOpenSettings;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final foreground = dark ? Colors.white : AppColors.ink;
    return Card(
      color: dark ? AppColors.hero : null,
      child: Padding(
        padding: const EdgeInsets.all(Gap.xl),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: foreground),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: Gap.s,
                runSpacing: Gap.s,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: foreground),
                    ),
                  ),
                  OriginTag(origin: origin),
                  DialogTriggerButton(
                    label: '資料來源',
                    icon: Icons.info_outline_rounded,
                    semanticLabel: '$title的資料來源',
                    onOpen: (context) => showSourceDialog(
                      context,
                      dataset: dataset,
                      origin: origin,
                      dataTime: state.hasResult && state.data is T
                          ? dataTime?.call(state.data as T)
                          : null,
                      fetchedAt: state.fetchedAt,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Gap.l),
              _body(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    switch (state.status) {
      case LoadStatus.idle:
      case LoadStatus.loading:
        return Semantics(
          liveRegion: true,
          child: const Row(
            children: [
              SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: Gap.m),
              Expanded(child: Text('正在讀取氣象資料')),
            ],
          ),
        );
      case LoadStatus.error:
        return _ErrorBody(
          message: state.errorMessage ?? '',
          onRetry: onRetry,
          onOpenSettings: state.error == CwaErrorKind.authRejected
              ? onOpenSettings
              : null,
        );
      case LoadStatus.stale:
      case LoadStatus.success:
        final data = state.data as T;
        final content = (isEmpty?.call(data) ?? false)
            ? Text(emptyText, key: const ValueKey('section-empty'))
            : builder(context, data);
        if (state.status == LoadStatus.success) return content;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              key: const ValueKey('stale-banner'),
              width: double.infinity,
              padding: const EdgeInsets.all(Gap.m),
              margin: const EdgeInsets.only(bottom: Gap.m),
              decoration: BoxDecoration(
                color: AppColors.amberSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '資料可能已過期，更新失敗（${state.errorMessage}）。'
                '最後取得時間 ${formatTaiwanFullDateTime(state.fetchedAt!)}',
                style: const TextStyle(color: AppColors.amberText),
              ),
            ),
            content,
          ],
        );
    }
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.message, this.onRetry, this.onOpenSettings});

  final String message;
  final VoidCallback? onRetry;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('section-error'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('目前無法取得資料', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: Gap.xs),
        Text(message),
        const SizedBox(height: Gap.s),
        Wrap(
          spacing: Gap.s,
          runSpacing: Gap.s,
          children: [
            if (onRetry != null)
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('重試'),
              ),
            if (onOpenSettings != null)
              OutlinedButton.icon(
                onPressed: onOpenSettings,
                icon: const Icon(Icons.key_rounded, size: 18),
                label: const Text('開啟 API 設定'),
              ),
          ],
        ),
      ],
    );
  }
}
