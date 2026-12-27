import 'package:app_do_an/navigator/navigator_widget/anpay_search_field.dart';
import 'dart:async';

import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/navigator_widget/transaction_detail_sheet.dart';
import 'package:app_do_an/navigator/navigator_widget/anpay_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:app_do_an/navigator/navigator_widget/anpay_empty_state.dart';
import 'package:intl/intl.dart';
import 'package:app_do_an/navigator/navigator_screen/transaction_statistics_screen.dart';

class ScheduleTabbar extends StatefulWidget {
  final bool showBackButton;
  final String? initialTransactionId;
  final String? navigationToken;

  const ScheduleTabbar({
    super.key,
    this.showBackButton = false,
    this.initialTransactionId,
    this.navigationToken,
  });

  @override
  State<ScheduleTabbar> createState() => ScheduleTabbarState();
}

class ScheduleTabbarState extends State<ScheduleTabbar> {
  static const int _pageSize = 20;

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  List<Map<String, dynamic>> _transactions = const [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _page = 0;
  int _requestVersion = 0;
  String? _error;

  String _type = 'ALL';
  String _direction = 'ALL';
  String _status = 'ALL';
  String _period = '30D';
  DateTimeRange? _customRange;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    loadTransactions();
    if (widget.initialTransactionId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openInitialTransaction();
      });
    }
  }

  @override
  void didUpdateWidget(covariant ScheduleTabbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final transactionChanged =
        oldWidget.initialTransactionId != widget.initialTransactionId;
    final tokenChanged = oldWidget.navigationToken != widget.navigationToken;
    if (widget.initialTransactionId != null &&
        (transactionChanged || tokenChanged)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openInitialTransaction();
      });
    }
  }

  Future<void> _openInitialTransaction() async {
    final transactionId = widget.initialTransactionId?.trim();
    if (!mounted || transactionId == null || transactionId.isEmpty) return;
    AppLogger.action('TRANSACTION notification deep link opened', {
      'id': AppLogger.mask(transactionId),
      'navigationToken': AppLogger.mask(widget.navigationToken),
    });
    await showTransactionDetailSheet(context, transactionId: transactionId);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> refreshFromOutside() => loadTransactions();

  void _handleScroll() {
    if (!_scrollController.hasClients ||
        _loading ||
        _loadingMore ||
        !_hasMore) {
      return;
    }
    if (_scrollController.position.extentAfter < 320) {
      _loadMore();
    }
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    // Invalidate in-flight pages immediately, including the debounce window.
    _requestVersion++;
    setState(() {
      _loading = true;
      _loadingMore = false;
    });
    _searchDebounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) loadTransactions();
    });
  }

  DateTimeRange _periodRange() {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    if (_period == 'CUSTOM' && _customRange != null) {
      final startDate = _customRange!.start;
      final endDate = _customRange!.end;
      return DateTimeRange(
        start: DateTime(startDate.year, startDate.month, startDate.day),
        end: DateTime(
          endDate.year,
          endDate.month,
          endDate.day,
          23,
          59,
          59,
          999,
        ),
      );
    }

    final days = switch (_period) {
      '7D' => 7,
      '90D' => 90,
      '180D' => 180,
      '365D' => 365,
      _ => 30,
    };
    final start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: days - 1));
    return DateTimeRange(start: start, end: end);
  }

  DateTimeRange? _exactDateFromSearch(String query) {
    final match = RegExp(
      r'^(\d{1,2})/(\d{1,2})/(\d{4})$',
    ).firstMatch(query.trim());
    if (match == null) return null;
    final day = int.tryParse(match.group(1)!);
    final month = int.tryParse(match.group(2)!);
    final year = int.tryParse(match.group(3)!);
    if (day == null || month == null || year == null) return null;
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return DateTimeRange(
      start: DateTime(year, month, day),
      end: DateTime(year, month, day, 23, 59, 59, 999),
    );
  }

  ({String? keyword, DateTime from, DateTime to}) _queryWindow() {
    final raw = _searchController.text.trim();
    final exactDate = _exactDateFromSearch(raw);
    final range = _periodRange();
    return (
      keyword: exactDate == null && raw.isNotEmpty ? raw : null,
      from: exactDate != null && exactDate.start.isAfter(range.start)
          ? exactDate.start
          : range.start,
      to: exactDate != null && exactDate.end.isBefore(range.end)
          ? exactDate.end
          : range.end,
    );
  }

  Future<void> loadTransactions() async {
    if (!mounted) return;
    _searchDebounce?.cancel();
    final requestVersion = ++_requestVersion;
    final window = _queryWindow();
    AppLogger.repo('TRANSACTION_UI', 'Reload transaction history', {
      'type': _type,
      'direction': _direction,
      'status': _status,
      'period': _period,
      'keyword': window.keyword,
      'from': window.from.toIso8601String(),
      'to': window.to.toIso8601String(),
    });

    if (!mounted) return;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
      _page = 0;
      _hasMore = true;
      _transactions = const [];
    });

    try {
      await _fetchHistory(0, requestVersion, window);
    } on ApiException catch (e) {
      if (!mounted || requestVersion != _requestVersion) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted && requestVersion == _requestVersion) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    final requestVersion = _requestVersion;
    final window = _queryWindow();
    final nextPage = _page + 1;
    setState(() => _loadingMore = true);
    try {
      await _fetchHistory(nextPage, requestVersion, window);
    } on ApiException catch (e) {
      if (mounted && requestVersion == _requestVersion) _show(e.message);
    } finally {
      if (mounted && requestVersion == _requestVersion) {
        setState(() => _loadingMore = false);
      }
    }
  }

  Future<void> _fetchHistory(
    int page,
    int requestVersion,
    ({String? keyword, DateTime from, DateTime to}) window,
  ) async {
    if (window.from.isAfter(window.to)) {
      setState(() => _hasMore = false);
      return;
    }
    final knownIds = _transactions.map((tx) => tx['id']?.toString()).toSet();
    final visible = <Map<String, dynamic>>[];
    // A page may contain only pending payments, leaving nothing to scroll.
    while (mounted && requestVersion == _requestVersion) {
      final result = await AppServices.transaction.list(
        page: page,
        size: _pageSize,
        type: _type,
        direction: _direction,
        status: _status,
        keyword: window.keyword,
        from: window.from,
        to: window.to,
      );
      if (!mounted || requestVersion != _requestVersion) return;

      for (final tx in result.items) {
        final status = tx['status']?.toString().toUpperCase();
        if (status != 'COMPLETED' && status != 'FAILED') continue;
        if (_status != 'ALL' && status != _status) continue;
        if (_type != 'ALL' && tx['type']?.toString().toUpperCase() != _type) {
          continue;
        }
        final direction = switch (tx['direction']?.toString().toUpperCase()) {
          'CREDIT' => 'IN',
          'DEBIT' => 'OUT',
          final value => value,
        };
        if (_direction != 'ALL' && direction != _direction) continue;
        final date = DateTime.tryParse(tx['createdAt']?.toString() ?? '');
        if (date == null ||
            date.isBefore(window.from) ||
            date.isAfter(window.to)) {
          continue;
        }
        final id = tx['id']?.toString();
        if (id == null || knownIds.add(id)) visible.add(tx);
      }
      if (!result.hasMore ||
          visible.length >= _pageSize ||
          result.items.isEmpty) {
        setState(() {
          _transactions = [..._transactions, ...visible];
          _page = page;
          _hasMore = result.hasMore && result.items.isNotEmpty;
        });
        return;
      }
      page++;
    }
  }

  Future<void> _openFilters() async {
    var draftType = _type;
    var draftDirection = _direction;
    var draftStatus = _status;
    var draftPeriod = _period;
    var draftCustom = _customRange;
    final endFieldKey = GlobalKey();

    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final today = DateUtils.dateOnly(DateTime.now());
          final range =
              draftCustom ??
              DateTimeRange(
                start: DateUtils.addDaysToDate(today, -29),
                end: today,
              );
          Future<void> chooseDate({required bool start}) async {
            final lastEnd = DateUtils.addDaysToDate(range.start, 365);
            final picked = await showDatePicker(
              context: context,
              firstDate: start ? DateTime(today.year - 10) : range.start,
              lastDate: start || lastEnd.isAfter(today) ? today : lastEnd,
              initialDate: start ? range.start : range.end,
              helpText: start ? 'Chọn ngày bắt đầu' : 'Chọn ngày kết thúc',
            );
            if (picked == null || !context.mounted) return;
            final from = start ? picked : range.start;
            var to = start ? range.end : picked;
            final latest = DateUtils.addDaysToDate(from, 365);
            if (to.isBefore(from)) to = from;
            if (to.isAfter(latest)) to = latest;
            setSheetState(() {
              draftCustom = DateTimeRange(start: from, end: to);
            });
          }

          Widget dateField(String label, DateTime date, {required bool start}) {
            return InkWell(
              onTap: () => chooseDate(start: start),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: label,
                  suffixIcon: const Icon(Icons.calendar_today_outlined),
                ),
                child: Text(DateFormat('dd/MM/yyyy').format(date)),
              ),
            );
          }

          return SafeArea(
            top: false,
            child: FractionallySizedBox(
              heightFactor: 0.88,
              child: Material(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
                      child: Row(
                        children: [
                          Text(
                            'Lọc giao dịch',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _filterTitle('Dòng tiền'),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _choiceChip(
                                  'Tất cả',
                                  'ALL',
                                  draftDirection,
                                  (value) => setSheetState(
                                    () => draftDirection = value,
                                  ),
                                ),
                                _choiceChip(
                                  'Tiền vào',
                                  'IN',
                                  draftDirection,
                                  (value) => setSheetState(
                                    () => draftDirection = value,
                                  ),
                                ),
                                _choiceChip(
                                  'Tiền ra',
                                  'OUT',
                                  draftDirection,
                                  (value) => setSheetState(
                                    () => draftDirection = value,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            _filterTitle('Loại giao dịch'),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _choiceChip(
                                  'Tất cả',
                                  'ALL',
                                  draftType,
                                  (value) =>
                                      setSheetState(() => draftType = value),
                                ),
                                _choiceChip(
                                  'Chuyển AnPay',
                                  'INTERNAL_TRANSFER',
                                  draftType,
                                  (value) =>
                                      setSheetState(() => draftType = value),
                                ),
                                _choiceChip(
                                  'Chuyển ngân hàng',
                                  'EXTERNAL_BANK_TRANSFER',
                                  draftType,
                                  (value) =>
                                      setSheetState(() => draftType = value),
                                ),
                                _choiceChip(
                                  'Rút tiền',
                                  'WITHDRAWAL',
                                  draftType,
                                  (value) =>
                                      setSheetState(() => draftType = value),
                                ),
                                _choiceChip(
                                  'Nạp tiền',
                                  'TOP_UP',
                                  draftType,
                                  (value) =>
                                      setSheetState(() => draftType = value),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            _filterTitle('Trạng thái'),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _choiceChip(
                                  'Tất cả',
                                  'ALL',
                                  draftStatus,
                                  (value) =>
                                      setSheetState(() => draftStatus = value),
                                ),
                                _choiceChip(
                                  'Thành công',
                                  'COMPLETED',
                                  draftStatus,
                                  (value) =>
                                      setSheetState(() => draftStatus = value),
                                ),
                                _choiceChip(
                                  'Thất bại',
                                  'FAILED',
                                  draftStatus,
                                  (value) =>
                                      setSheetState(() => draftStatus = value),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            _filterTitle('Thời gian'),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _choiceChip(
                                  '7 ngày',
                                  '7D',
                                  draftPeriod,
                                  (value) =>
                                      setSheetState(() => draftPeriod = value),
                                ),
                                _choiceChip(
                                  '30 ngày',
                                  '30D',
                                  draftPeriod,
                                  (value) =>
                                      setSheetState(() => draftPeriod = value),
                                ),
                                _choiceChip(
                                  '3 tháng',
                                  '90D',
                                  draftPeriod,
                                  (value) =>
                                      setSheetState(() => draftPeriod = value),
                                ),
                                _choiceChip(
                                  '6 tháng',
                                  '180D',
                                  draftPeriod,
                                  (value) =>
                                      setSheetState(() => draftPeriod = value),
                                ),
                                _choiceChip(
                                  '1 năm',
                                  '365D',
                                  draftPeriod,
                                  (value) =>
                                      setSheetState(() => draftPeriod = value),
                                ),
                                _choiceChip('Tùy chọn', 'CUSTOM', draftPeriod, (
                                  value,
                                ) {
                                  setSheetState(() {
                                    draftPeriod = value;
                                    draftCustom = range;
                                  });
                                  WidgetsBinding.instance.addPostFrameCallback((
                                    _,
                                  ) {
                                    final field = endFieldKey.currentContext;
                                    if (field != null) {
                                      Scrollable.ensureVisible(field);
                                    }
                                  });
                                }),
                              ],
                            ),
                            if (draftPeriod == 'CUSTOM') ...[
                              const SizedBox(height: 16),
                              dateField('Từ ngày', range.start, start: true),
                              const SizedBox(height: 12),
                              KeyedSubtree(
                                key: endFieldKey,
                                child: dateField(
                                  'Đến ngày',
                                  range.end,
                                  start: false,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                side: BorderSide(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () {
                                setSheetState(() {
                                  draftType = 'ALL';
                                  draftDirection = 'ALL';
                                  draftStatus = 'ALL';
                                  draftPeriod = '30D';
                                  draftCustom = null;
                                });
                              },
                              child: const Text('Đặt lại'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: () =>
                                  Navigator.pop(sheetContext, true),
                              child: const Text('Áp dụng'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (applied != true || !mounted) return;
    setState(() {
      _type = draftType;
      _direction = draftDirection;
      _status = draftStatus;
      _period = draftPeriod;
      _customRange = draftCustom;
    });
    loadTransactions();
  }

  Widget _filterTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800)),
    );
  }

  Widget _choiceChip(
    String label,
    String value,
    String selected,
    ValueChanged<String> onSelected,
  ) {
    final colors = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(label),
      selected: value == selected,
      selectedColor: colors.primary.withValues(alpha: 0.12),
      checkmarkColor: colors.primary,
      labelStyle: value == selected
          ? TextStyle(color: colors.primary)
          : null,
      onSelected: (_) => onSelected(value),
    );
  }

  bool get _hasCustomFilters =>
      _type != 'ALL' ||
      _direction != 'ALL' ||
      _status != 'ALL' ||
      _period != '30D';

  String _periodLabel() {
    if (_period == 'CUSTOM' && _customRange != null) {
      return '${DateFormat('dd/MM/yyyy').format(_customRange!.start)} - ${DateFormat('dd/MM/yyyy').format(_customRange!.end)}';
    }
    return switch (_period) {
      '7D' => '7 ngày',
      '90D' => '3 tháng',
      '180D' => '6 tháng',
      '365D' => '1 năm',
      _ => '30 ngày',
    };
  }

  List<_HistoryEntry> _entries() {
    final result = <_HistoryEntry>[];
    String? lastDate;
    for (final tx in _transactions) {
      final createdAt = DateTime.tryParse(
        tx['createdAt']?.toString() ?? '',
      )?.toLocal();
      final date = createdAt == null
          ? 'Không rõ ngày'
          : DateFormat('dd/MM/yyyy').format(createdAt);
      if (date != lastDate) {
        result.add(_HistoryEntry.header(date));
        lastDate = date;
      }
      result.add(_HistoryEntry.item(tx));
    }
    return result;
  }

  Future<void> _openTransaction(Map<String, dynamic> tx) async {
    final id = tx['id']?.toString();
    if (id == null || id.isEmpty) return;
    await showTransactionDetailSheet(
      context,
      transactionId: id,
      initialData: tx,
    );
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: anPayAppBar(
        context,
        title: 'Lịch sử giao dịch',
        showBackButton: widget.showBackButton,
        actions: [
          IconButton(
            tooltip: 'Thống kê thu – chi',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const TransactionStatisticsScreen(),
              ),
            ),
            icon: const Icon(Icons.insights),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: colors.surfaceContainerLowest,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AnPaySearchField(
                        borderSide: BorderSide(color: Colors.grey.shade400),
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        onClear: () {
                          _searchDebounce?.cancel();
                          loadTransactions();
                        },
                        hintText: 'Tìm tên, mã giao dịch hoặc ngân hàng',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton.filledTonal(
                          tooltip: 'Bộ lọc',
                          onPressed: _openFilters,
                          icon: const Icon(Icons.tune),
                        ),
                        if (_hasCustomFilters)
                          Positioned(
                            right: 2,
                            top: 2,
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: colors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final (value, label) in const [
                        ('ALL', 'Tất cả'),
                        ('IN', 'Tiền vào'),
                        ('OUT', 'Tiền ra'),
                      ])
                        _choiceChip(label, value, _direction, (_) {
                          if (_direction == value) return;
                          setState(() => _direction = value);
                          loadTransactions();
                        }),
                      ActionChip(
                        label: Text(_periodLabel()),
                        onPressed: _openFilters,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_month_outlined,
                      size: 15,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Phạm vi: ${_periodLabel()}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const Spacer(),
                    if (_transactions.isNotEmpty)
                      Text(
                        '${_transactions.length}${_hasMore ? '+' : ''} giao dịch',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: loadTransactions,
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return ListView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 250),
          Center(child: CircularProgressIndicator()),
        ],
      );
    }

    if (_error != null && _transactions.isEmpty) {
      return ListView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 190),
          const Icon(Icons.cloud_off_outlined, size: 54, color: Colors.grey),
          const SizedBox(height: 12),
          const Center(child: Text('Không tải được lịch sử giao dịch')),
          const SizedBox(height: 6),
          Center(child: Text(_error!, textAlign: TextAlign.center)),
          const SizedBox(height: 12),
          Center(
            child: OutlinedButton(
              onPressed: loadTransactions,
              child: const Text('Thử lại'),
            ),
          ),
        ],
      );
    }

    if (_transactions.isEmpty) {
      return ListView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 96),
          AnPayEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Không tìm thấy giao dịch phù hợp',
            description: 'Thử đổi từ khóa, bộ lọc hoặc khoảng thời gian.',
          ),
        ],
      );
    }

    final entries = _entries();
    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 28),
      itemCount: entries.length + (_loadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= entries.length) {
          return const Padding(
            padding: EdgeInsets.all(18),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        final entry = entries[index];
        if (entry.date != null) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(4, 15, 4, 8),
            child: Text(
              entry.date!,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
          );
        }
        return _transactionCard(entry.data!);
      },
    );
  }

  Widget _transactionCard(Map<String, dynamic> tx) {
    final amount = (tx['amount'] as num?)?.toInt() ?? 0;
    final direction = tx['direction']?.toString().toUpperCase() ?? '';
    final incoming = direction == 'IN' || direction == 'CREDIT';
    final createdAt = DateTime.tryParse(
      tx['createdAt']?.toString() ?? '',
    )?.toLocal();
    final title = tx['title']?.toString() ?? _fallbackTitle(tx);
    final counterpartyName = tx['counterpartyName']?.toString();
    final counterpartyAccount = tx['counterpartyAccount']?.toString();
    final bankName = tx['bankName']?.toString();
    final status = tx['status']?.toString() ?? '';

    final failedDemo = tx['type'] == 'UTILITY_DEMO' && status == 'FAILED';
    final sign = failedDemo ? '' : (incoming ? '+' : '-');

    final subtitleParts = <String>[
      if (counterpartyName != null && counterpartyName.isNotEmpty)
        counterpartyName,
      if (bankName != null && bankName.isNotEmpty) bankName,
      if (counterpartyAccount != null && counterpartyAccount.isNotEmpty)
        counterpartyAccount,
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openTransaction(tx),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: incoming ? Colors.green.shade50 : Colors.red.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  incoming ? Icons.south_west : Icons.north_east,
                  color: failedDemo
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : (incoming
                            ? Colors.green.shade700
                            : Colors.red.shade700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    if (subtitleParts.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitleParts.join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        if (createdAt != null)
                          Text(
                            DateFormat('HH:mm').format(createdAt),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        if (createdAt != null) const SizedBox(width: 8),
                        Text(
                          _statusLabel(status),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: _statusColor(status),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$sign${NumberFormat('#,###', 'vi_VN').format(amount)} ₫',
                style: TextStyle(
                  color: failedDemo
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : (incoming
                            ? Colors.green.shade700
                            : Colors.red.shade700),
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fallbackTitle(Map<String, dynamic> tx) {
    final type = tx['type']?.toString() ?? '';
    final direction = tx['direction']?.toString().toUpperCase() ?? '';
    if (type == 'LUCKY_MONEY') {
      return direction == 'IN' ? 'Nhận lì xì' : 'Gửi lì xì';
    }
    if (type == 'INTERNAL_TRANSFER') {
      return direction == 'IN' ? 'Nhận tiền' : 'Chuyển tiền';
    }
    if (type == 'EXTERNAL_BANK_TRANSFER') return 'Chuyển ngân hàng';
    if (type == 'WITHDRAWAL') return 'Rút tiền về ngân hàng';
    if (type == 'TOP_UP') return 'Nạp tiền';
    return 'Giao dịch AnPay';
  }

  String _statusLabel(String status) {
    switch (status.toUpperCase()) {
      case 'COMPLETED':
        return 'Thành công';
      case 'WAITING_OPEN':
        return 'Lì xì chờ mở';
      case 'EXPIRED':
        return 'Đã hết hạn';
      case 'PENDING':
      case 'AUTH_REQUIRED':
      case 'OTP_REQUIRED':
        return 'Đang xử lý';
      case 'FAILED':
        return 'Thất bại';
      case 'CANCELLED':
      case 'CANCELED':
        return 'Đã hủy';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'COMPLETED':
        return Colors.green.shade700;
      case 'PENDING':
      case 'AUTH_REQUIRED':
      case 'OTP_REQUIRED':
        return Colors.orange.shade700;
      case 'WAITING_OPEN':
        return Colors.orange.shade700;
      case 'FAILED':
      case 'CANCELLED':
      case 'CANCELED':
        return Colors.red.shade700;
      default:
        return Colors.grey.shade600;
    }
  }
}

class _HistoryEntry {
  final String? date;
  final Map<String, dynamic>? data;

  const _HistoryEntry._({this.date, this.data});

  factory _HistoryEntry.header(String date) => _HistoryEntry._(date: date);

  factory _HistoryEntry.item(Map<String, dynamic> data) =>
      _HistoryEntry._(data: data);
}
