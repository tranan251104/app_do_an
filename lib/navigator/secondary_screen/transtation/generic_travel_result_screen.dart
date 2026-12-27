import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/navigator/navigator_widget/provider_logo.dart';
import 'package:flutter/material.dart';
import 'package:app_do_an/navigator/service/app_data.dart';
import 'package:app_do_an/navigator/model/payment_account.dart';
import 'package:app_do_an/navigator/fourth_screen/transfer_money_form_screen.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_balance_card.dart';

class GenericTravelResultScreen extends StatelessWidget {
  final String title;
  final String type;
  final String from;
  final String to;
  final String date;
  final int passengers;
  final String? returnDate;

  const GenericTravelResultScreen({
    super.key,
    required this.title,
    required this.type,
    required this.from,
    required this.to,
    required this.date,
    this.passengers = 1,
    this.returnDate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backDate = returnDate;
    return Scaffold(
      appBar: AppBar(title: const Text('Chuyến phù hợp'), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('$from → $to', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text('$date • $passengers khách'),
            const SizedBox(height: 12),
            ListTile(
              tileColor: theme.colorScheme.primaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: const Icon(Icons.info_outline),
              title: const Text('Lịch trình và giá minh họa cho từng chiều.'),
            ),
            const SizedBox(height: 16),
            ..._tripCards(context, from, to, date),
            if (backDate != null) ...[
              const SizedBox(height: 16),
              Text('Chiều về • $backDate', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              ..._tripCards(context, to, from, backDate),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _tripCards(
    BuildContext context,
    String origin,
    String destination,
    String day,
  ) {
    final theme = Theme.of(context);
    final trips = AppData.getMockTrips(type, origin, destination);
    if (trips.isEmpty) return [const Text('Chưa có chuyến phù hợp.')];
    return [
      for (final (index, trip) in trips.indexed)
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          elevation: 0,
          color: theme.colorScheme.surfaceContainerLowest,
          child: ListTile(
            leading: ProviderLogo(
              trip.brand,
              size: 40,
              fallback: CircleAvatar(
                child: Icon(switch (type) {
                  'plane' => Icons.flight_outlined,
                  'train' => Icons.train_outlined,
                  'bus' => Icons.directions_bus_outlined,
                  _ => Icons.directions_car_outlined,
                }),
              ),
            ),
            title: Text('${trip.time} • ${trip.brand}'),
            subtitle: Text(
              '${trip.type}\n${formatWalletAmount(trip.price)} / khách',
            ),
            isThreeLine: true,
            titleAlignment: ListTileTitleAlignment.center,
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              AppLogger.action('TRAVEL trip selected', {
                'type': type,
                'brand': trip.brand,
              });
              Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => TransferMoneyFormScreen(
                    account: PaymentAccount.fromService(
                      serviceName: title,
                      provider: trip.brand,
                      detail:
                          '$origin → $destination • $day • ${trip.time} • $passengers khách',
                      accountNumber: 'TRIP/${type.toUpperCase()}/$index',
                    ),
                    presetAmount: trip.price * passengers,
                  ),
                ),
              );
            },
          ),
        ),
    ];
  }
}
