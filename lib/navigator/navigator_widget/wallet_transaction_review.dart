import 'package:app_do_an/navigator/navigator_widget/provider_logo.dart';
import 'package:flutter/material.dart';

class WalletTransactionReview extends StatelessWidget {
  const WalletTransactionReview({
    super.key,
    required this.title,
    required this.heading,
    required this.details,
    required this.notice,
    this.action = 'Xác nhận và tiếp tục',
  });

  final String title;
  final String heading;
  final List<(String, String)> details;
  final String notice;
  final String action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              heading,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            WalletTransactionDetails(details: details),
            const SizedBox(height: 16),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              tileColor: theme.colorScheme.primaryContainer,
              leading: Icon(
                Icons.info_outline,
                color: theme.colorScheme.onPrimaryContainer,
              ),
              title: Text(notice, style: theme.textTheme.bodySmall),
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(action),
            ),
          ],
        ),
      ),
    );
  }
}

class WalletTransactionDetails extends StatelessWidget {
  const WalletTransactionDetails({super.key, required this.details});

  final List<(String, String)> details;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLowest,
      child: Column(
        children: [
          for (final (index, (label, value)) in details.indexed) ...[
            if (index > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            ListTile(
              leading: label == 'Nhà cung cấp' ? ProviderLogo(value) : null,
              title: Text(label, style: theme.textTheme.labelMedium),
              subtitle: Text(value, style: theme.textTheme.titleSmall),
            ),
          ],
        ],
      ),
    );
  }
}
