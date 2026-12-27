import 'package:flutter/material.dart';

class TransactionActionRow extends StatelessWidget {
  const TransactionActionRow({
    super.key,
    required this.secondaryLabel,
    this.secondaryIcon,
    required this.onSecondary,
    required this.primary,
    required this.onPrimary,
  });

  final String secondaryLabel;
  final IconData? secondaryIcon;
  final VoidCallback? onSecondary;
  final Widget primary;
  final VoidCallback? onPrimary;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: const Size(0, 52),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Expanded(
            child: OutlinedButton.icon(
              style: style.copyWith(
                backgroundColor: const WidgetStatePropertyAll(Colors.white),
                side: const WidgetStatePropertyAll(
                  BorderSide(color: Color(0xFFCAC4D0)),
                ),
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              onPressed: onSecondary,
              icon: secondaryIcon == null
                  ? null
                  : Icon(secondaryIcon, size: 18),
              label: Text(secondaryLabel, textAlign: TextAlign.center),
            ),
          ),
          Expanded(
            child: FilledButton(
              style: style,
              onPressed: onPrimary,
              child: primary,
            ),
          ),
        ],
      ),
    );
  }
}
