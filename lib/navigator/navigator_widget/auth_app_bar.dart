import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

AppBar authAppBar(BuildContext context, {required String title}) {
  final theme = Theme.of(context);
  final brandColor = theme.colorScheme.primary;
  return AppBar(
    automaticallyImplyLeading: false,
    backgroundColor: theme.scaffoldBackgroundColor,
    foregroundColor: theme.colorScheme.onSurface,
    systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
    ),
    elevation: 0,
    scrolledUnderElevation: 0,
    surfaceTintColor: Colors.transparent,
    titleSpacing: 24,
    title: Row(
      children: [
        Icon(Icons.account_balance_wallet_outlined, color: brandColor),
        const SizedBox(width: 8),
        Text(
          'AnPay',
          style: TextStyle(
            color: brandColor,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.end,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}
