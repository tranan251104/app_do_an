import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/navigator/navigator_widget/service_menu.dart';
import 'package:flutter/material.dart';
import 'package:app_do_an/navigator/secondary_screen/bill/generic_bill_screen.dart';
import 'package:app_do_an/navigator/service/app_data.dart';

class BillScreen extends StatelessWidget {
  const BillScreen({super.key});

  static Widget serviceScreen(Map<String, dynamic> service) =>
      GenericBillScreen(
        title: service['title'],
        inputLabel: service['inputLabel'],
        hintText: service['hint'],
        serviceType: service['type'],
        providers: List<String>.from(service['providers']),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thanh toán hóa đơn'),
        centerTitle: true,
      ),
      body: ServiceMenu(
        items: [
          for (final item in AppData.billServices)
            (
              icon: item['icon'] as IconData,
              label: item['label'] as String,
              onTap: () {
                AppLogger.action('BILL service selected', {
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
