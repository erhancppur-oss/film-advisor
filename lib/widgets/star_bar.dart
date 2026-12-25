import 'package:flutter/material.dart';

/// Five tappable stars. A tap on the current value clears it.
class StarBar extends StatelessWidget {
  const StarBar({super.key, required this.value, required this.onChanged, this.size = 34});
  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (int i = 1; i <= 5; i++)
        Semantics(
          button: true,
          selected: i <= value,
          label: '$i / 5',
          child: InkResponse(
            radius: size * 0.7,
            onTap: () => onChanged(i == value ? 0 : i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
              child: AnimatedScale(
                scale: i <= value ? 1.08 : 1,
                duration: const Duration(milliseconds: 180),
                child: Icon(i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: size, color: i <= value ? const Color(0xFFFFC23D) : cs.outline),
              ),
            ),
          ),
        ),
    ]);
  }
}
