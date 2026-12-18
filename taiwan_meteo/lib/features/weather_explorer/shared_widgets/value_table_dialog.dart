import 'package:flutter/material.dart';

/// Text-equivalent table for a chart; scrolls inside its own container.
Future<void> showValueTableDialog(
  BuildContext context, {
  required String title,
  required List<String> columns,
  required List<List<String>> rows,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            key: const ValueKey('value-table'),
            columnSpacing: 20,
            columns: [
              for (final column in columns) DataColumn(label: Text(column)),
            ],
            rows: [
              for (final row in rows)
                DataRow(cells: [for (final cell in row) DataCell(Text(cell))]),
            ],
          ),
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
