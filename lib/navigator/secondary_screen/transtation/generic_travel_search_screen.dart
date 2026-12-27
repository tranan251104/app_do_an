import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'generic_travel_result_screen.dart';

class GenericTravelSearchScreen extends StatefulWidget {
  final String title;
  final String type; // 'plane', 'train', 'bus'

  const GenericTravelSearchScreen({
    super.key,
    required this.title,
    required this.type,
  });

  @override
  State<GenericTravelSearchScreen> createState() =>
      _GenericTravelSearchScreenState();
}

class _GenericTravelSearchScreenState extends State<GenericTravelSearchScreen> {
  final _fromController = TextEditingController();
  final _toController = TextEditingController();
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  DateTime? _returnDate;
  int _passengers = 1;
  bool _roundTrip = false;

  bool get _hasReturnOption =>
      const ['plane', 'train', 'bus'].contains(widget.type);

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({bool isReturn = false}) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final first = isReturn ? _selectedDate : today;
    final selected = isReturn ? _returnDate ?? _selectedDate : _selectedDate;
    final date = await showDatePicker(
      context: context,
      initialDate: selected.isBefore(first) ? first : selected,
      firstDate: first,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (!mounted || date == null) return;
    setState(() {
      if (isReturn) {
        _returnDate = date;
      } else {
        _selectedDate = date;
        if (_returnDate?.isBefore(date) ?? false) _returnDate = null;
      }
    });
  }

  void _search() {
    final from = _fromController.text.trim();
    final to = _toController.text.trim();
    if (from.isEmpty || to.isEmpty || (_roundTrip && _returnDate == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Vui lòng nhập điểm đi, điểm đến và chọn ngày về nếu đi khứ hồi.',
          ),
        ),
      );
      return;
    }
    AppLogger.action('TRAVEL search pressed', {
      'type': widget.type,
      'passengers': _passengers,
    });
    final departure = DateFormat('dd/MM/yyyy').format(_selectedDate);
    final returnDate = _returnDate;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => GenericTravelResultScreen(
          title: widget.title,
          type: widget.type,
          from: from,
          to: to,
          date: departure,
          passengers: _passengers,
          returnDate: _roundTrip && returnDate != null
              ? DateFormat('dd/MM/yyyy').format(returnDate)
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Tìm chuyến đi'), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            Text('Bạn muốn đi đâu?', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(widget.title),
            const SizedBox(height: 16),
            if (_hasReturnOption) ...[
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Một chiều'),
                    selected: !_roundTrip,
                    onSelected: (_) => setState(() => _roundTrip = false),
                  ),
                  ChoiceChip(
                    label: const Text('Khứ hồi'),
                    selected: _roundTrip,
                    onSelected: (_) => setState(() => _roundTrip = true),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            _input('Điểm đi', Icons.location_on_outlined, _fromController),
            const SizedBox(height: 12),
            _input('Điểm đến', Icons.flag_outlined, _toController),
            const SizedBox(height: 12),
            _dateTile(context, 'Ngày khởi hành', _selectedDate, _pickDate),
            if (_roundTrip) ...[
              const SizedBox(height: 8),
              _dateTile(
                context,
                'Ngày về',
                _returnDate,
                () => _pickDate(isReturn: true),
              ),
            ],
            if (_hasReturnOption) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _passengers,
                decoration: const InputDecoration(
                  labelText: 'Số hành khách',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (var count = 1; count <= 9; count++)
                    DropdownMenuItem(value: count, child: Text('$count khách')),
                ],
                onChanged: (count) => setState(() => _passengers = count ?? 1),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _search,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              child: const Text('Tìm chuyến'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dateTile(
    BuildContext context,
    String label,
    DateTime? date,
    VoidCallback open,
  ) {
    return ListTile(
      tileColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: const Icon(Icons.calendar_month_outlined),
      title: Text(label),
      subtitle: Text(
        date == null ? 'Chọn ngày' : DateFormat('dd/MM/yyyy').format(date),
      ),
      titleAlignment: ListTileTitleAlignment.center,
      trailing: const Icon(Icons.chevron_right),
      onTap: open,
    );
  }

  Widget _input(String label, IconData icon, TextEditingController controller) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        prefixIcon: Icon(icon),
        labelText: label,
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      ),
    );
  }
}
