import 'package:flutter/material.dart';

class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    required this.title,
    this.description,
    this.screenLabel,
    this.showBrand = true,
  });

  final String title;
  final String? description;
  final String? screenLabel;
  final bool showBrand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showBrand) ...[
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: Color(0xFF5734B5),
              ),
              const SizedBox(width: 8),
              const Text(
                'AnPay',
                style: TextStyle(
                  color: Color(0xFF5734B5),
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                ),
              ),
              if (screenLabel case final label?) ...[
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 28),
        ],
        Text(
          title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        if (description case final description?) ...[
          const SizedBox(height: 8),
          Text(
            description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
