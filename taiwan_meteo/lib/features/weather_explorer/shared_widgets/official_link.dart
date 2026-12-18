import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// Key-free official URL as selectable text plus a copy action.
class OfficialLink extends StatelessWidget {
  const OfficialLink({super.key, required this.url, required this.label});

  final String url;
  final String label;

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    await Clipboard.setData(ClipboardData(text: url));
    messenger?.showSnackBar(const SnackBar(content: Text('已複製官方連結')));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: Gap.xs),
        SelectableText(
          url,
          style: const TextStyle(color: AppColors.blue, fontSize: 13),
        ),
        const SizedBox(height: Gap.s),
        OutlinedButton.icon(
          key: ValueKey('copy-$url'),
          onPressed: () => _copy(context),
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('複製官方連結'),
        ),
      ],
    );
  }
}
