import 'package:app_do_an/navigator/model/bank_catalog.dart';
import 'package:app_do_an/navigator/navigator_widget/anpay_search_field.dart';
import 'package:flutter/material.dart';

Future<BankOption?> showBankPicker(
  BuildContext context, {
  required String title,
}) {
  FocusScope.of(context).unfocus();
  var query = '';
  final suggested = [
    for (final code in const ['VCB', 'TCB', 'MB', 'BIDV'])
      ...bankCatalog.where((bank) => bank.code == code),
  ];
  return showModalBottomSheet<BankOption>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) {
        final filtered = bankCatalog
            .where((bank) => bank.matches(query))
            .toList();
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.78,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: AnPaySearchField(
                      onChanged: (value) => setSheetState(() => query = value),
                      hintText: 'Tìm theo tên hoặc mã ngân hàng',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        if (query.trim().isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Wrap(
                                spacing: 8,
                                children: [
                                  for (final bank in suggested)
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.account_balance_outlined,
                                        size: 16,
                                      ),
                                      label: Text(bank.name),
                                      onPressed: () =>
                                          Navigator.pop(sheetContext, bank),
                                    ),
                                ],
                              ),
                            ),
                          ),

                        if (filtered.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(
                              child: Text('Không tìm thấy ngân hàng'),
                            ),
                          ),
                        for (final (index, bank) in filtered.indexed) ...[
                          if (index > 0) const Divider(height: 1),
                          ListTile(
                            leading: BankLogo(bank: bank, size: 44),
                            title: Text(
                              bank.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text('${bank.code} · BIN ${bank.bin}'),
                            titleAlignment: ListTileTitleAlignment.center,
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.pop(sheetContext, bank),
                          ),
                        ],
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
}

class BankLogo extends StatelessWidget {
  final BankOption bank;
  final double size;

  const BankLogo({super.key, required this.bank, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Image.network(
        bank.logoUrl,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            bank.code,
            maxLines: 1,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
          ),
        ),
      ),
    );
  }
}
