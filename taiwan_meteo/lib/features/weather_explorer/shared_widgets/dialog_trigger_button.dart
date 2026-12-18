import 'package:flutter/material.dart';

/// A button that opens a dialog and returns keyboard focus to itself when
/// the dialog closes (including Escape).
class DialogTriggerButton extends StatefulWidget {
  const DialogTriggerButton({
    super.key,
    required this.label,
    required this.onOpen,
    this.icon,
    this.semanticLabel,
    this.filled = false,
  });

  final String label;
  final IconData? icon;
  final String? semanticLabel;
  final bool filled;
  final Future<void> Function(BuildContext context) onOpen;

  @override
  State<DialogTriggerButton> createState() => _DialogTriggerButtonState();
}

class _DialogTriggerButtonState extends State<DialogTriggerButton> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'dialog-trigger');

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    _focusNode.requestFocus();
    await widget.onOpen(context);
    if (mounted) _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final label = Text(widget.label);
    final Widget button;
    if (widget.filled) {
      button = widget.icon == null
          ? FilledButton(focusNode: _focusNode, onPressed: _open, child: label)
          : FilledButton.icon(
              focusNode: _focusNode,
              onPressed: _open,
              icon: Icon(widget.icon, size: 20),
              label: label,
            );
    } else {
      button = widget.icon == null
          ? OutlinedButton(
              focusNode: _focusNode,
              onPressed: _open,
              child: label,
            )
          : OutlinedButton.icon(
              focusNode: _focusNode,
              onPressed: _open,
              icon: Icon(widget.icon, size: 20),
              label: label,
            );
    }
    if (widget.semanticLabel == null) return button;
    return Semantics(
      label: widget.semanticLabel,
      button: true,
      excludeSemantics: true,
      child: button,
    );
  }
}
