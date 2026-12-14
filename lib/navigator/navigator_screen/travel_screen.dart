import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/navigator/navigator_widget/service_menu.dart';
import 'package:flutter/material.dart';
import 'package:app_do_an/navigator/secondary_screen/transtation/generic_travel_search_screen.dart';

class TravelScreen extends StatelessWidget {
  final int walletBalance;
  const TravelScreen({super.key, required this.walletBalance});

  static const services = <Map<String, dynamic>>[
    {"icon": Icons.flight, "label": "Vé máy bay", "type": "plane"},
    {"icon": Icons.train, "label": "Vé tàu hỏa", "type": "train"},
    {"icon": Icons.directions_bus, "label": "Vé xe khách", "type": "bus"},
    {"icon": Icons.local_taxi, "label": "Đặt taxi", "type": "taxi"},
    {"icon": Icons.directions_car, "label": "Thuê xe tự lái", "type": "car"},
  ];

  static Widget serviceScreen(Map<String, dynamic> service) =>
      GenericTravelSearchScreen(title: service['label'], type: service['type']);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đi lại'), centerTitle: true),
      body: ServiceMenu(
        items: [
          for (final item in services)
            (
              icon: item['icon'] as IconData,
              label: item['label'] as String,
              onTap: () {
                AppLogger.action('TRAVEL service selected', {
                  'label': item['label'],
                });
                Navigator.of(context).push<void>(
                  MaterialPageRoute(builder: (_) => serviceScreen(item)),
                );
              },
            ),
        ],
      ),
    );
  }
}
