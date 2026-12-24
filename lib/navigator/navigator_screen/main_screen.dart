import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/navigator/navigator_widget/auth_actions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MainScreen extends StatefulWidget {
  final bool fromLogin;
  const MainScreen({super.key, required this.fromLogin});

  @override
  State<MainScreen> createState() => _StateMainScreen();
}

class _StateMainScreen extends State<MainScreen> {
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Chào mừng đến với AnPay'),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
            children: [
              const SizedBox(height: 20),
              SizedBox(
                height: (MediaQuery.sizeOf(context).height * .32)
                    .clamp(96.0, 260.0)
                    .toDouble(),
                width: double.infinity,
                child: Image.asset("assets/images/AnPay.png"),
              ),

              const SizedBox(height: 16),
              const Text(
                'Bạn đã sẵn sàng sử dụng ví AnPay.',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                  fontFamily: "Poppins",
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            child: FilledButton(
              style: authButtonStyle,
              onPressed: () async {
                AppLogger.action('WELCOME go to home pressed', {
                  'fromLogin': widget.fromLogin,
                });
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool('isLoggedIn', true);
                if (context.mounted) context.go('/tabbar');
              },
              child: const Text('Trang chủ'),
            ),
          ),
        ),
      ),
    );
  }
}
