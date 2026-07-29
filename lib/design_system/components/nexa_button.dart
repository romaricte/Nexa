import 'package:flutter/material.dart';

enum NexaButtonStyle { primary, secondary, text }

class NexaButton extends StatelessWidget {
  const NexaButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.style = NexaButtonStyle.primary,
    this.expand = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final NexaButtonStyle style;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final child = icon == null
        ? Text(label, textAlign: TextAlign.center)
        : expand
        ? Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [Icon(icon), const SizedBox(width: 8), Text(label)],
          );

    final button = switch (style) {
      NexaButtonStyle.primary => FilledButton(
        onPressed: onPressed,
        child: child,
      ),
      NexaButtonStyle.secondary => OutlinedButton(
        onPressed: onPressed,
        child: child,
      ),
      NexaButtonStyle.text => TextButton(onPressed: onPressed, child: child),
    };

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
