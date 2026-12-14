import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/navigator/navigator_widget/service_menu.dart';
import 'package:flutter/material.dart';
import 'package:app_do_an/navigator/secondary_screen/telecom/phone_topup_screen.dart';
import 'package:app_do_an/navigator/secondary_screen/telecom/card_phone_topup_screen.dart';
import 'package:app_do_an/navigator/secondary_screen/telecom/generic_package_screen.dart';
import 'package:app_do_an/navigator/service/app_data.dart';

class TelecomScreen extends StatelessWidget {
  final int walletBalance;
  const TelecomScreen({super.key, required this.walletBalance});

  static List<Map<String, dynamic>> servicesFor(int walletBalance) => [
    {
      "icon": Icons.phone_android,
      "label": "Nạp điện thoại",
      "screen": PhoneTopupScreen(walletBalance: walletBalance),
    },
    {
      "icon": Icons.credit_card,
      "label": "Mua thẻ cào",
      "screen": CardTopupScreen(walletBalance: walletBalance),
    },
    {
      "icon": Icons.network_wifi,
      "label": "Đăng ký 3G/4G",
      "screen": GenericPackageScreen(
        title: "Đăng ký 3G/4G",
        providers: ["Viettel", "MobiFone", "VinaPhone"],
        packagesByProvider: AppData.dataPackagesByProvider,
      ),
    },
    {
      "icon": Icons.music_note,
      "label": "Nhạc chờ",
      "screen": GenericPackageScreen(
        title: "Đăng ký Nhạc chờ",
        providers: ["Viettel iMuzik", "MobiFone FunRing"],
        packagesByProvider: AppData.musicPackagesByProvider,
      ),
    },
    {
      "icon": Icons.tv,
      "label": "Internet/TV",
      "screen": GenericPackageScreen(
        title: "Internet/Truyền hình",
        providers: ["FPT Play", "K+", "VieON"],
        packagesByProvider: AppData.tvPackagesByProvider,
      ),
    },
    {
      "icon": Icons.receipt_long,
      "label": "Chuyển vùng",
      "screen": GenericPackageScreen(
        title: "Chuyển vùng quốc tế",
        providers: ["Viettel", "VinaPhone"],
        packagesByProvider: AppData.roamingPackagesByProvider,
      ),
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dịch vụ viễn thông'),
        centerTitle: true,
      ),
      body: ServiceMenu(
        items: [
          for (final item in servicesFor(walletBalance))
            (
              icon: item['icon'] as IconData,
              label: item['label'] as String,
              onTap: () {
                AppLogger.action('TELECOM service selected', {
                  'label': item['label'],
                });
                Navigator.of(context).push<void>(
                  MaterialPageRoute(builder: (_) => item['screen'] as Widget),
                );
              },
            ),
        ],
      ),
    );
  }
}
