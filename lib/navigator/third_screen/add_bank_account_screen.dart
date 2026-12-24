import 'package:app_do_an/navigator/navigator_widget/bank_picker.dart';
import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/navigator/model/bank_catalog.dart';
import 'package:app_do_an/navigator/model/payment_account.dart';
import 'package:flutter/material.dart';

class BankAccountFormResult {
  final PaymentAccount account;
  final bool saveAccount;

  const BankAccountFormResult({
    required this.account,
    required this.saveAccount,
  });
}

class AddBankAccountScreen extends StatefulWidget {
  const AddBankAccountScreen({super.key});

  @override
  State<AddBankAccountScreen> createState() => _AddBankAccountScreenState();
}

class _AddBankAccountScreenState extends State<AddBankAccountScreen> {
  BankOption? _selectedBank;
  final _accountController = TextEditingController();
  final _ownerController = TextEditingController();
  bool _saveAccount = true;

  bool get isFormValid {
    final account = _accountController.text.trim();
    return _selectedBank != null &&
        RegExp(r'^\d{6,20}$').hasMatch(account) &&
        _ownerController.text.trim().length >= 2;
  }

  @override
  void initState() {
    super.initState();
    _accountController.addListener(_redraw);
    _ownerController.addListener(_redraw);
  }

  @override
  void dispose() {
    _accountController.removeListener(_redraw);
    _ownerController.removeListener(_redraw);
    _accountController.dispose();
    _ownerController.dispose();
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  Future<void> _chooseBank() async {
    AppLogger.action('EXTERNAL_TRANSFER choose bank pressed');
    final result = await showBankPicker(context, title: 'Chọn ngân hàng nhận');
    if (mounted && result != null) {
      AppLogger.action('EXTERNAL_TRANSFER bank selected', {
        'bank': result.name,
        'bankBin': result.bin,
      });
      setState(() => _selectedBank = result);
    }
  }

  void _submit() {
    AppLogger.action('EXTERNAL_TRANSFER recipient continue pressed', {
      'bank': _selectedBank?.name,
      'account': AppLogger.mask(_accountController.text.trim()),
      'saveBeneficiary': _saveAccount,
    });

    if (!isFormValid) return;

    final bank = _selectedBank!;
    final account = PaymentAccount.fromBank(
      bankName: bank.name,
      bankBin: bank.bin,
      bankCode: bank.code,
      logoUrl: bank.logoUrl,
      accountNumber: _accountController.text.trim(),
      ownerName: _ownerController.text.trim().toUpperCase(),
    );

    Navigator.pop(
      context,
      BankAccountFormResult(account: account, saveAccount: _saveAccount),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chuyển đến ngân hàng'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.amber.shade50,
            padding: const EdgeInsets.all(12),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.science_outlined, color: Colors.deepPurple),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Chế độ mô phỏng: Backend AnPay sẽ trừ số dư trong ví demo và ghi giao dịch, nhưng không có tiền thật được chuyển vào ngân hàng bên ngoài.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _chooseBank,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Ngân hàng nhận',
                        prefixIcon: _selectedBank == null
                            ? const Icon(Icons.account_balance_outlined)
                            : Padding(
                                padding: const EdgeInsets.all(10),
                                child: BankLogo(bank: _selectedBank!, size: 28),
                              ),
                        suffixIcon: const Icon(Icons.keyboard_arrow_down),
                      ),
                      child: Text(
                        _selectedBank?.name ?? 'Chọn ngân hàng',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _accountController,
                    decoration: const InputDecoration(
                      labelText: 'Số tài khoản',
                      hintText: 'Nhập 6 - 20 chữ số',
                      filled: true,
                      fillColor: Colors.white,
                      prefixIcon: Icon(Icons.credit_card),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _ownerController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Tên người nhận (giả lập)',
                      hintText: 'NGUYEN VAN A',
                      filled: true,
                      fillColor: Colors.white,
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  color: Colors.white,
                  child: SwitchListTile(
                    value: _saveAccount,
                    onChanged: (value) => setState(() => _saveAccount = value),
                    title: const Text('Lưu người thụ hưởng'),
                    subtitle: const Text(
                      'Lưu tài khoản này để chuyển nhanh lần sau',
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed: isFormValid ? _submit : null,
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Tiếp tục',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
