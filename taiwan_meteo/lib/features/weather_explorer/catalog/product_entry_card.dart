import 'package:flutter/material.dart';

import '../domain/dataset_catalog.dart';
import '../shared_widgets/official_link.dart';
import '../shared_widgets/theme.dart';

/// Official product entry that is linked but not loaded or parsed.
class ProductEntryCard extends StatelessWidget {
  const ProductEntryCard({super.key, required this.entry});

  final CwaProductEntry entry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.xl),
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
                    entry.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.amberSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    '官方資料入口・尚未載入',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.amberText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Gap.m),
            Text(entry.description),
            const SizedBox(height: Gap.l),
            OfficialLink(url: entry.url, label: entry.urlLabel),
          ],
        ),
      ),
    );
  }
}

/// The 數值預報 topic page.
class NumericalPage extends StatelessWidget {
  const NumericalPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProductEntryCard(entry: CwaProductEntries.numerical);
  }
}
