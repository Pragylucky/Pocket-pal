import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'palette.dart';
import 'sticker_budget_jar.dart';

/// Editing rules for the local, sticker-style amount pad.
String stickerAmountAfterKey(String current, String key) {
  final value = current.replaceAll(',', '');
  if (key == 'back') {
    return value.isEmpty ? '' : value.substring(0, value.length - 1);
  }
  if (key == 'clear') return '';
  if (key == '.') {
    return value.contains('.') ? value : '${value.isEmpty ? '0' : value}.';
  }
  if (!RegExp(r'^\d$').hasMatch(key)) return value;
  final parts = value.split('.');
  if (parts.length == 2 && parts.last.length >= 2) return value;
  if (parts.first.length >= 9 && parts.length == 1) return value;
  if (parts.first.length >= 9 && parts.length == 2 && parts.last.isEmpty) {
    return '$value$key';
  }
  if (value == '0') return key == '0' ? '0' : key;
  return '$value$key';
}

/// Only used by the Sticker Zine theme. The value stays in the caller's
/// controller so paste, validation and persistence use the same code path.
class StickerAmountPad extends StatelessWidget {
  const StickerAmountPad({
    required this.controller,
    required this.enabled,
    required this.animate,
    this.onPaste,
    super.key,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool animate;
  final VoidCallback? onPaste;

  void _key(String key) {
    if (!enabled) return;
    final value = stickerAmountAfterKey(controller.text, key);
    if (value == controller.text) return;
    HapticFeedback.selectionClick();
    controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: themedCardDecoration(lavender, 18),
        child: Row(
          children: [
            Text(
              '₹',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                color: ink,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (_, value, _) => AnimatedSwitcher(
                  duration: animate
                      ? const Duration(milliseconds: 130)
                      : Duration.zero,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween(begin: .96, end: 1.0).animate(animation),
                      child: child,
                    ),
                  ),
                  child: Align(
                    key: ValueKey(value.text),
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value.text.isEmpty ? '0' : value.text,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -2,
                          color: ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (onPaste != null)
              IconButton(
                tooltip: 'Paste payment amount from copied text',
                onPressed: enabled ? onPaste : null,
                icon: const Icon(Icons.content_paste_rounded),
              ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      for (final row in const [
        ['1', '2', '3'],
        ['4', '5', '6'],
        ['7', '8', '9'],
        ['.', '0', 'back'],
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Row(
            children: [
              for (final key in row)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: StickerPressable(
                      enabled: true,
                      animate: animate,
                      child: SizedBox(
                        height: 51,
                        child: OutlinedButton(
                          onPressed: enabled ? () => _key(key) : null,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: key == 'back' ? lavender : surface,
                            foregroundColor: ink,
                            padding: EdgeInsets.zero,
                            side: BorderSide(color: ink, width: 2.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: key == 'back'
                              ? const Icon(
                                  Icons.backspace_outlined,
                                  semanticLabel: 'Delete last digit',
                                )
                              : Text(
                                  key,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          onPressed: enabled ? () => _key('clear') : null,
          child: const Text('Clear amount'),
        ),
      ),
    ],
  );
}
