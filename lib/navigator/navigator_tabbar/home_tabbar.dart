import 'dart:math' as math;

import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/navigator_widget/provider_logo.dart';
import 'package:flutter/material.dart';
import 'package:app_do_an/navigator/navigator_widget/service_search.dart';
import 'package:app_do_an/navigator/navigator_widget/service_menu.dart';
import 'package:app_do_an/navigator/navigator_screen/transaction_statistics_screen.dart';

import 'package:app_do_an/navigator/navigator_screen/bill_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/financial_service_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/lottery_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/notification_center_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/qr_main_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/service_category_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/ai_chat_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/travel_screen.dart';
import 'package:app_do_an/navigator/navigator_tabbar/topup_tabbar.dart';
import 'package:app_do_an/navigator/navigator_tabbar/telecom_screen.dart';
import 'package:app_do_an/navigator/secondary_screen/recharge_screen.dart';
import 'package:app_do_an/navigator/secondary_screen/telecom/generic_package_screen.dart';
import 'package:app_do_an/navigator/secondary_screen/telecom/phone_topup_screen.dart';
import 'package:app_do_an/navigator/secondary_screen/transfermoney_screen.dart';
import 'package:app_do_an/navigator/secondary_screen/withdrawal_screen.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_balance_card.dart';
import 'package:app_do_an/navigator/service/app_data.dart';

class HomeTabbar extends StatefulWidget {
  final bool isActive;
  final bool refreshHeaderOnStart;
  final String? initialAction;
  final String? navigationToken;

  const HomeTabbar({
    super.key,
    this.isActive = true,
    this.refreshHeaderOnStart = true,
    this.initialAction,
    this.navigationToken,
  });

  @override
  State<HomeTabbar> createState() => _HomeTabbarState();
}

class _HomeTabbarState extends State<HomeTabbar> {
  static const _gridColumnCount = 4;
  static const _gridTopPadding = 12.0;

  static final List<Map<String, dynamic>> _popularItems = [
    {"icon": Icons.phone_android, "label": "Viễn thông"},
    {"icon": Icons.local_activity, "label": "Xổ số, giải trí"},
    {"icon": Icons.receipt_long, "label": "Hóa đơn"},
    {"icon": Icons.flight_takeoff, "label": "Du lịch, đi lại"},
    {"icon": Icons.attach_money, "label": "Vay tiền mặt"},
    {"icon": Icons.health_and_safety, "label": "Mua bảo hiểm"},
    {"icon": Icons.savings, "label": "Gửi tiết kiệm"},
    {"icon": Icons.apps, "label": "Xem tất cả"},
  ];

  static final List<Map<String, dynamic>> _catalogOnlyItems = [
    {"icon": Icons.network_wifi, "label": "Đăng ký 3G/4G"},
    {"icon": Icons.live_tv, "label": "Internet/TV"},
    {"icon": Icons.shopping_bag, "label": "Mua sắm"},
    {"icon": Icons.restaurant, "label": "Ăn uống"},
    {"icon": Icons.school, "label": "Giáo dục"},
    {"icon": Icons.local_hospital, "label": "Y tế"},
    {"icon": Icons.directions_car, "label": "Giao thông"},
    {"icon": Icons.volunteer_activism, "label": "Quyên góp"},
    {"icon": Icons.cloud, "label": "Dịch vụ số"},
  ];

  static final List<Map<String, dynamic>> _partnerItems = [
    {"icon": Icons.videogame_asset, "label": "Garena"},
    {"icon": Icons.movie, "label": "CGV"},
    {"icon": Icons.theaters, "label": "Galaxy"},
    {"icon": Icons.local_shipping, "label": "SPX"},
    {"icon": Icons.tv, "label": "FPT Play"},
    {"icon": Icons.confirmation_num, "label": "Ticketbox"},
    {"icon": Icons.video_library, "label": "VieON"},
    {"icon": Icons.apps, "label": "Xem thêm"},
  ];

  static final _serviceItems = [
    ..._popularItems.where((item) => item["label"] != "Xem tất cả"),
    ..._catalogOnlyItems,
  ];

  static final _allPartnerItems = [
    ..._partnerItems.where((item) => item["label"] != "Xem thêm"),
    {"icon": Icons.shopping_cart, "label": "Shopee"},
    {"icon": Icons.local_taxi, "label": "Grab"},
    {"icon": Icons.motorcycle, "label": "Be"},
    {"icon": Icons.airplanemode_active, "label": "Traveloka"},
    {"icon": Icons.shopping_bag, "label": "Tiki"},
    {"icon": Icons.movie_filter, "label": "Netflix"},
    {"icon": Icons.local_hospital, "label": "Bệnh viện Vinmec"},
    {"icon": Icons.flight, "label": "Vietnam Airlines"},
    {"icon": Icons.local_cafe, "label": "The Coffee House"},
  ];

  bool _isHidden = true;
  int _walletBalance = 0;
  bool _balanceLoaded = false;
  String? _walletCode;
  int _unreadNotificationCount = 0;

  @override
  void initState() {
    super.initState();
    if (widget.refreshHeaderOnStart) _refreshHomeHeader();
    if (widget.initialAction != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleInitialNotificationAction();
      });
    }
  }

  @override
  void didUpdateWidget(covariant HomeTabbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _refreshHomeHeader();
    }
    final actionChanged = oldWidget.initialAction != widget.initialAction;
    final tokenChanged = oldWidget.navigationToken != widget.navigationToken;
    if (widget.initialAction != null && (actionChanged || tokenChanged)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleInitialNotificationAction();
      });
    }
  }

  Future<void> _handleInitialNotificationAction() async {
    if (!mounted) return;
    final action = widget.initialAction?.trim().toLowerCase();
    AppLogger.action('HOME notification deep link action', {
      'action': action,
      'navigationToken': AppLogger.mask(widget.navigationToken),
    });

    switch (action) {
      case 'phone_topup':
        await _loadBalance();
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PhoneTopupScreen(walletBalance: _walletBalance),
          ),
        );
        if (mounted) _refreshHomeHeader();
        break;
      case 'service_catalog':
        await _showServiceCatalog(partnersOnly: false);
        break;
    }
  }

  Future<void> _refreshHomeHeader() async {
    await Future.wait([_loadBalance(), _loadUnreadCount()]);
  }

  Future<void> _loadBalance() async {
    AppLogger.repo('HOME_UI', 'Refreshing wallet balance');
    try {
      final wallet = await AppServices.wallet.me();
      final currentBalance = (wallet['availableBalance'] as num?)?.toInt() ?? 0;
      if (mounted) {
        setState(() {
          _walletBalance = currentBalance;
          _balanceLoaded = wallet['availableBalance'] is num;
          _walletCode = wallet['walletCode']?.toString();
        });
        AppLogger.success('HOME_UI', 'Wallet balance refreshed', {
          'availableBalance': currentBalance,
        });
      }
    } on ApiException catch (e, stackTrace) {
      AppLogger.error(
        'HOME_UI',
        'Wallet balance refresh failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _loadUnreadCount() async {
    AppLogger.repo('HOME_UI', 'Refreshing unread notification count');
    try {
      final count = await AppServices.notification.unreadCount();
      if (!mounted) return;
      setState(() => _unreadNotificationCount = count);
      AppLogger.success('HOME_UI', 'Unread notification count refreshed', {
        'count': count,
      });
    } on ApiException catch (e, stackTrace) {
      AppLogger.error(
        'HOME_UI',
        'Unread notification count refresh failed',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final gridRowHeight = 66 + 2.5 * MediaQuery.textScalerOf(context).scale(12);
    final gridRowCount =
        (math.max(_popularItems.length, _partnerItems.length) /
                _gridColumnCount)
            .ceil();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AiChatScreen()),
          );
        },
        tooltip: 'Trợ lý AI',
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        child: const Icon(Icons.auto_awesome),
      ),
      appBar: AppBar(
        toolbarHeight: 0,
        automaticallyImplyLeading: false,
        backgroundColor: colors.primary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 76),
        child: Column(
          children: [
            ColoredBox(
              color: colors.primary,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 12, 0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ServiceSearch(entries: _searchEntries()),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: "Trung tâm thông báo",
                          onPressed: () async {
                            AppLogger.action(
                              'HOME: notifications button pressed',
                            );
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const NotificationCenterScreen(),
                              ),
                            );
                            _loadUnreadCount();
                          },
                          icon: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                Icons.notifications_outlined,
                                color: colors.onPrimary,
                              ),
                              if (_unreadNotificationCount > 0)
                                Positioned(
                                  right: -7,
                                  top: -7,
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minWidth: 17,
                                      minHeight: 17,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: colors.primary,
                                        width: 1.5,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      _unreadNotificationCount > 99
                                          ? '99+'
                                          : _unreadNotificationCount.toString(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  WalletBalanceCard(
                    balance: _balanceLoaded ? _walletBalance : null,
                    walletCode: _walletCode,
                    hideBalance: _isHidden,
                    onToggleBalance: () =>
                        setState(() => _isHidden = !_isHidden),
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    colors.primary,
                    colors.primary,
                    theme.scaffoldBackgroundColor,
                    theme.scaffoldBackgroundColor,
                  ],
                  stops: const [0, .5, .5, 1],
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Material(
                color: colors.surfaceContainerLowest,
                elevation: 3,
                shadowColor: Colors.black26,
                borderRadius: BorderRadius.circular(18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _quickButton(
                      context,
                      Icons.arrow_outward,
                      'Chuyển tiền',
                      () => _openWalletScreen(const TransferMoneyScreen()),
                    ),
                    _quickButton(
                      context,
                      Icons.add_card_outlined,
                      'Nạp tiền',
                      () => _openWalletScreen(const RechargeScreen()),
                    ),
                    _quickButton(
                      context,
                      Icons.south_outlined,
                      'Rút tiền',
                      () => _openWalletScreen(const WithdrawalScreen()),
                    ),
                    _quickButton(
                      context,
                      Icons.qr_code_rounded,
                      'QR',
                      () => _openWalletScreen(const QrMainScreen()),
                    ),
                    _quickButton(
                      context,
                      Icons.local_activity_outlined,
                      'Ưu đãi',
                      () => _openWalletScreen(
                        const TopUpTabbar(showBackButton: true),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  TabBar(
                    labelColor: colors.primary,
                    unselectedLabelColor: colors.onSurfaceVariant,
                    indicatorColor: colors.primary,
                    tabs: const [
                      Tab(text: "Phổ biến"),
                      Tab(text: "Ưu đãi Đối tác"),
                    ],
                  ),
                  SizedBox(
                    height: _gridTopPadding + gridRowHeight * gridRowCount,
                    child: TabBarView(
                      children: [
                        _buildGrid(_popularItems, gridRowHeight),
                        _buildGrid(_partnerItems, gridRowHeight),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                margin: EdgeInsets.zero,
                color: colors.primaryContainer,
                elevation: 0,
                child: ListTile(
                  leading: Icon(
                    Icons.insights,
                    color: colors.onPrimaryContainer,
                  ),
                  title: const Text('Chi tiêu tháng này'),
                  subtitle: const Text('Xem thống kê thu – chi'),
                  titleAlignment: ListTileTitleAlignment.center,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      _openWalletScreen(const TransactionStatisticsScreen()),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openWalletScreen(Widget screen) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) await _refreshHomeHeader();
  }

  Widget _quickButton(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: TextButton(
        onPressed: () {
          AppLogger.action('HOME quick action pressed', {'label': label});
          onTap();
        },
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 26),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<ServiceSearchEntry> _searchEntries() {
    const childLabelsInCatalog = {'Đăng ký 3G/4G', 'Internet/TV'};
    const financialCategories = {
      FinancialServiceType.loan: 'Vay tiền mặt',
      FinancialServiceType.insurance: 'Mua bảo hiểm',
      FinancialServiceType.saving: 'Gửi tiết kiệm',
    };
    return [
      for (final item in _serviceItems)
        if (!childLabelsInCatalog.contains(item['label']))
          ServiceSearchEntry(
            label: item['label'] as String,
            icon: item['icon'] as IconData,
            keywords: item['label'] == 'Xổ số, giải trí' ? 'mua vé số' : '',
            onOpen: () => _handleMenuItem(item),
          ),
      for (final item in _allPartnerItems)
        ServiceSearchEntry(
          label: item['label'] as String,
          icon: item['icon'] as IconData,
          category: 'Đối tác',
          onOpen: () => _handleMenuItem(item),
        ),
      for (final item in TelecomScreen.servicesFor(_walletBalance))
        ServiceSearchEntry(
          label: item['label'] as String,
          icon: item['icon'] as IconData,
          category: 'Viễn thông',
          keywords: switch (item['label']) {
            'Đăng ký 3G/4G' => 'gói data Viettel MobiFone VinaPhone',
            'Internet/TV' => 'truyền hình',
            'Chuyển vùng' => 'chuyển vùng quốc tế roaming',
            _ => '',
          },
          onOpen: () => _openSearchScreen(item['screen'] as Widget),
        ),
      for (final item in AppData.billServices)
        ServiceSearchEntry(
          label: item['label'] as String,
          icon: item['icon'] as IconData,
          category: 'Hóa đơn',
          keywords: '${item['title']} ${(item['providers'] as List).join(' ')}',
          onOpen: () => _openSearchScreen(BillScreen.serviceScreen(item)),
        ),
      for (final item in TravelScreen.services)
        ServiceSearchEntry(
          label: item['label'] as String,
          icon: item['icon'] as IconData,
          category: 'Du lịch, đi lại',
          onOpen: () => _openSearchScreen(TravelScreen.serviceScreen(item)),
        ),
      for (final category in serviceCategories.entries)
        for (final service in category.value.services)
          ServiceSearchEntry(
            label: service.label,
            icon: service.icon,
            category: category.key,
            onOpen: () => _openSearchScreen(service.screen()),
          ),
      for (final category in financialCategories.entries)
        for (final product in FinancialProductCatalog.forType(category.key))
          ServiceSearchEntry(
            label: product.name,
            icon: Icons.account_balance_wallet_outlined,
            category: category.value,
            keywords: product.provider,
            onOpen: () => _openSearchScreen(
              FinancialServiceScreen(
                type: category.key,
                initialProduct: product,
              ),
            ),
          ),
    ];
  }

  Future<void> _openSearchScreen(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    if (mounted) _loadBalance();
  }

  Future<void> _handleMenuItem(Map<String, dynamic> item) async {
    final label = item["label"] as String;
    AppLogger.action('HOME service pressed', {'label': label});
    final partnerPackages = AppData.partnerPackagesByProvider[label];
    if (partnerPackages != null) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => GenericPackageScreen(
            title: label,
            providers: [label],
            packagesByProvider: {label: partnerPackages},
            showProviderPicker: false,
            packageLabel:
                AppData.partnerItemLabels[label] ?? "Chọn gói hoặc dịch vụ",
            searchHint: "Tìm kiếm",
            actionLabel: "Xem chi tiết",
            itemUnit: "lựa chọn",
            selectionLabel: "Lựa chọn",
          ),
        ),
      );
      if (mounted) _loadBalance();
      return;
    }

    final category = serviceCategories[label];
    if (category != null) {
      await _openLevelOneService(
        title: label,
        subtitle: category.subtitle,
        services: category.services,
      );
      if (mounted) _loadBalance();
      return;
    }

    switch (label) {
      case "Viễn thông":
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TelecomScreen(walletBalance: _walletBalance),
          ),
        );
        break;
      case "Xổ số, giải trí":
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LotteryScreen(walletBalance: _walletBalance),
          ),
        );
        break;
      case "Hóa đơn":
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BillScreen()),
        );
        break;
      case "Du lịch, đi lại":
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TravelScreen(walletBalance: _walletBalance),
          ),
        );
        break;
      case "Vay tiền mặt":
        await _openFinancialService(FinancialServiceType.loan);
        break;
      case "Mua bảo hiểm":
        await _openFinancialService(FinancialServiceType.insurance);
        break;
      case "Gửi tiết kiệm":
        await _openFinancialService(FinancialServiceType.saving);
        break;
      case "Đăng ký 3G/4G":
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => GenericPackageScreen(
              title: "Đăng ký 3G/4G",
              providers: const ["Viettel", "MobiFone", "VinaPhone"],
              packagesByProvider: AppData.dataPackagesByProvider,
            ),
          ),
        );
        break;
      case "Internet/TV":
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => GenericPackageScreen(
              title: "Internet/Truyền hình",
              providers: const ["FPT Play", "K+", "VieON"],
              packagesByProvider: AppData.tvPackagesByProvider,
            ),
          ),
        );
        break;
      case "Xem tất cả":
        await _showServiceCatalog(partnersOnly: false);
        break;
      case "Xem thêm":
        await _showServiceCatalog(partnersOnly: true);
        break;
    }

    if (mounted) _loadBalance();
  }

  Future<void> _openFinancialService(FinancialServiceType type) async {
    AppLogger.action('HOME financial service opened', {
      'type': type.toString(),
    });
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => FinancialServiceScreen(type: type)),
    );
  }

  Future<void> _openLevelOneService({
    required String title,
    required String subtitle,
    required List<ServiceCategoryItem> services,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceCategoryScreen(
          title: title,
          subtitle: subtitle,
          services: services,
        ),
      ),
    );
  }

  Future<void> _showServiceCatalog({required bool partnersOnly}) async {
    AppLogger.action('HOME service catalog opened', {
      'partnersOnly': partnersOnly,
    });
    final items = partnersOnly ? _allPartnerItems : _serviceItems;
    FocusScope.of(context).unfocus();
    final selected = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.78,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Text(
                  partnersOnly ? 'Tất cả đối tác' : 'Tất cả dịch vụ',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(
                child: ServiceMenu(
                  items: [
                    for (final item in items)
                      (
                        icon: item['icon'] as IconData,
                        label: item['label'] as String,
                        onTap: () => Navigator.of(sheetContext).pop(item),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || selected == null) return;
    AppLogger.action('HOME catalog item pressed', {'label': selected['label']});
    await _handleMenuItem(selected);
  }

  Widget _buildGrid(List<Map<String, dynamic>> items, double rowHeight) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, _gridTopPadding, 16, 0),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _gridColumnCount,
        mainAxisExtent: rowHeight,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        final colors = Theme.of(context).colorScheme;
        return GestureDetector(
          onTap: () {
            AppLogger.action('HOME grid item pressed', {
              'label': item['label'],
            });
            _handleMenuItem(item);
          },
          child: Column(
            children: [
              ProviderLogo(
                item['label'] as String,
                size: 52,
                fallback: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  radius: 26,
                  child: Icon(item["icon"], color: colors.onPrimaryContainer),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item["label"],
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        );
      },
    );
  }
}
