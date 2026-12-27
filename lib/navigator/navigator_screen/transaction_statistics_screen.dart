import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/features/transaction/data/transaction_summary.dart';
import 'package:app_do_an/navigator/navigator_widget/transaction_detail_sheet.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class TransactionStatisticsScreen extends StatefulWidget {
  const TransactionStatisticsScreen({super.key});
  @override
  State<TransactionStatisticsScreen> createState() =>
      _TransactionStatisticsScreenState();
}

enum _Period {
  week('Tuần'),
  month('Tháng'),
  year('Năm');

  const _Period(this.label);
  final String label;

  DateTime startOf(DateTime date) => switch (this) {
    week => DateTime(date.year, date.month, date.day - date.weekday + 1),
    month => DateTime(date.year, date.month),
    year => DateTime(date.year),
  };

  DateTime shift(DateTime start, int offset) => switch (this) {
    week => DateTime(start.year, start.month, start.day + offset * 7),
    month => DateTime(start.year, start.month + offset),
    year => DateTime(start.year + offset),
  };

  DateTime bucket(DateTime start, int offset) => this == year
      ? DateTime(start.year, start.month + offset)
      : DateTime(start.year, start.month, start.day + offset);

  String format(DateTime start) => switch (this) {
    week =>
      '${DateFormat('dd/MM').format(start)} – ${DateFormat('dd/MM/yyyy').format(bucket(start, 6))}',
    month => 'Tháng ${DateFormat('MM/yyyy').format(start)}',
    year => 'Năm ${start.year}',
  };
}

class _TransactionStatisticsScreenState
    extends State<TransactionStatisticsScreen> {
  _Period _period = _Period.month;
  DateTime _start = _Period.month.startOf(DateTime.now());
  TransactionSummary? _summary;
  bool _loading = true;
  String? _error;
  int _request = 0;
  final _money = NumberFormat.currency(
    locale: 'vi_VN',
    symbol: '₫',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    final start = _start;
    final end = _period.shift(start, 1);
    setState(() {
      _loading = true;
      _error = null;
      _summary = null;
    });
    try {
      final transactions = <Map<String, dynamic>>[];
      final ids = <String>{};
      var page = 0;
      while (true) {
        final result = await AppServices.transaction.list(
          page: page,
          size: 100,
          status: 'COMPLETED',
          from: start,
          to: end.subtract(const Duration(microseconds: 1)),
        );
        if (!mounted || request != _request) return;
        if (result.page != page || (result.items.isEmpty && result.hasMore)) {
          throw StateError('Invalid pagination');
        }
        for (final tx in result.items) {
          final id = tx['id']?.toString();
          if (id == null || ids.add(id)) transactions.add(tx);
        }
        if (!result.hasMore) break;
        page++;
      }
      setState(
        () => _summary = TransactionSummary(
          transactions,
          start,
          endExclusive: end,
        ),
      );
    } catch (_) {
      if (mounted && request == _request) {
        setState(
          () => _error = 'Không tải đủ dữ liệu thống kê. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  void _changePeriod(int offset) {
    setState(() => _start = _period.shift(_start, offset));
    _load();
  }

  void _openGroup(String name, List<Map<String, dynamic>> transactions) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(TransactionSummary.typeLabel(name))),
          body: ListView.separated(
            itemCount: transactions.length,
            separatorBuilder: (_, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final tx = transactions[index];
              final incoming = TransactionSummary.incoming(tx);
              final id = tx['id']?.toString();
              return ListTile(
                leading: Icon(
                  incoming ? Icons.south_west : Icons.north_east,
                  color: incoming ? Colors.green : Colors.deepOrange,
                ),
                title: Text(
                  tx['counterpartyName']?.toString() ??
                      tx['title']?.toString() ??
                      TransactionSummary.typeLabel(name),
                ),
                subtitle: Text(
                  DateFormat('dd/MM/yyyy HH:mm').format(
                    DateTime.parse(tx['createdAt'].toString()).toLocal(),
                  ),
                ),
                trailing: Text(
                  '${incoming ? '+' : '-'}${_money.format(TransactionSummary.amount(tx))}',
                ),
                onTap: id == null || id.isEmpty
                    ? null
                    : () => showTransactionDetailSheet(
                        context,
                        transactionId: id,
                        initialData: tx,
                      ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    final now = DateTime.now();
    final bucketCount = switch (_period) {
      _Period.week => 7,
      _Period.month => DateTime(_start.year, _start.month + 1, 0).day,
      _Period.year => 12,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Thống kê thu – chi')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                for (final period in _Period.values)
                  ChoiceChip(
                    label: Text(period.label),
                    selected: _period == period,
                    onSelected: (selected) {
                      if (!selected || period == _period) return;
                      setState(() {
                        _period = period;
                        _start = period.startOf(DateTime.now());
                      });
                      _load();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Kỳ trước',
                  onPressed: () => _changePeriod(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    _period.format(_start),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Kỳ sau',
                  onPressed: !_start.isBefore(_period.startOf(now))
                      ? null
                      : () => _changePeriod(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null) ...[
              Text(_error!, textAlign: TextAlign.center),
              TextButton(onPressed: _load, child: const Text('Thử lại')),
            ] else if (summary != null) ...[
              _totalCard('Tiền vào', summary.income, Colors.green),
              _totalCard('Tiền ra', summary.expense, Colors.deepOrange),
              _totalCard(
                'Chênh lệch',
                summary.income - summary.expense,
                Colors.purple,
              ),
              const SizedBox(height: 12),
              const Text(
                'Chỉ tính số tiền của giao dịch thành công; không cộng thêm phí. Khoản nạp/chuyển vào ví cũng được tính là tiền vào.',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 24),
              if (summary.transactions.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Kỳ này chưa có giao dịch thành công.',
                    textAlign: TextAlign.center,
                  ),
                )
              else ...[
                Text(
                  _period == _Period.year ? 'Theo tháng' : 'Theo ngày',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const Text(
                  'Xanh: tiền vào · Cam: tiền ra',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 200,
                  child: LineChart(
                    LineChartData(
                      minX: 1,
                      maxX: bucketCount.toDouble(),
                      minY: 0,
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 54,
                            getTitlesWidget: (value, meta) => Text(
                              NumberFormat.compact(locale: 'vi').format(value),
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: _period == _Period.month
                                ? 5
                                : _period == _Period.year
                                ? 2
                                : 1,
                            reservedSize: 28,
                            getTitlesWidget: (value, _) {
                              final bucket = _period.bucket(
                                _start,
                                value.toInt() - 1,
                              );
                              return Text(
                                _period == _Period.year
                                    ? '${bucket.month}'
                                    : '${bucket.day}',
                              );
                            },
                          ),
                        ),
                      ),
                      lineBarsData: [
                        for (final incoming in [true, false])
                          LineChartBarData(
                            spots: [
                              for (var index = 0; index < bucketCount; index++)
                                FlSpot(
                                  (index + 1).toDouble(),
                                  summary.totalBetween(
                                    _period.bucket(_start, index),
                                    _period.bucket(_start, index + 1),
                                    incoming,
                                  ),
                                ),
                            ],
                            color: incoming ? Colors.green : Colors.deepOrange,
                            barWidth: 3,
                            dotData: const FlDotData(show: false),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Nhóm giao dịch',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                for (final group in summary.groups.entries)
                  Card(
                    child: ListTile(
                      title: Text(TransactionSummary.typeLabel(group.key)),
                      subtitle: Text(
                        '${group.value.length} giao dịch · ${_money.format(group.value.fold<double>(0, (sum, tx) => sum + TransactionSummary.amount(tx)))}',
                      ),
                      titleAlignment: ListTileTitleAlignment.center,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openGroup(group.key, group.value),
                    ),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _totalCard(String label, double value, Color color) => Card(
    color: color.withValues(alpha: .08),
    elevation: 0,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: 6),
          Text(
            _money.format(value),
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );
}
