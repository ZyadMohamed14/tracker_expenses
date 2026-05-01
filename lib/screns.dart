import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../models/expense.dart';
import 'app_provider.dart';
import 'app_theme.dart';
import 'common_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) return const Center(child: CircularProgressIndicator(color: AppTheme.accent));
        if (!provider.hasInitialBalance) return _SetupScreen(provider: provider);
        return _HomeContent(provider: provider);
      },
    );
  }
}

// ─── Setup Screen ───────────────────────────────────────────────────────────

class _SetupScreen extends StatefulWidget {
  final AppProvider provider;
  const _SetupScreen({required this.provider});

  @override
  State<_SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<_SetupScreen> {
  final _cashCtrl = TextEditingController();
  final _instaCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  @override
  void dispose() { _cashCtrl.dispose(); _instaCtrl.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final cash = double.tryParse(_cashCtrl.text.replaceAll(',', '')) ?? 0;
    final instapay = double.tryParse(_instaCtrl.text.replaceAll(',', '')) ?? 0;
    await widget.provider.setInitialBalance(cash: cash, instapay: instapay);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: AppTheme.accent.withOpacity(0.1), shape: BoxShape.circle),
                  child: const Icon(Icons.account_balance_wallet, color: AppTheme.accent, size: 56),
                ),
                const SizedBox(height: 24),
                const Text('أهلاً بك! 👋',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                const SizedBox(height: 8),
                const Text('أدخل رأس المال الأولي لبدء التتبع',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 15), textAlign: TextAlign.center),
                const SizedBox(height: 40),
                _SetupField(icon: Icons.money, iconColor: AppTheme.cashColor, title: 'رصيد الكاش', controller: _cashCtrl),
                const SizedBox(height: 16),
                _SetupField(icon: Icons.payment, iconColor: AppTheme.instaPayColor, title: 'رصيد الإنستاباي', controller: _instaCtrl),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('ابدأ الآن'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SetupField extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final TextEditingController controller;

  const _SetupField({required this.icon, required this.iconColor, required this.title, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: iconColor.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: iconColor, size: 20), const SizedBox(width: 8),
            Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 12),
          TextFormField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.right,
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700),
            validator: (v) {
              if (v == null || v.isEmpty) return null;
              final p = double.tryParse(v.replaceAll(',', ''));
              if (p == null || p < 0) return 'مبلغ غير صالح';
              return null;
            },
            decoration: const InputDecoration(hintText: '0', suffixText: 'جنيه',
                suffixStyle: TextStyle(color: AppTheme.textSecondary)),
          ),
        ],
      ),
    );
  }
}

// ─── Home Content ───────────────────────────────────────────────────────────

class _HomeContent extends StatelessWidget {
  final AppProvider provider;
  const _HomeContent({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: AppTheme.primaryDark,
              title: const Text('المصروفات الشخصية'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.edit_note, color: AppTheme.accent),
                  onPressed: () => _showEditBalanceDialog(context),
                ),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 16),
                  BalanceCard(label: 'إجمالي الرصيد', amount: provider.balance.total,
                      color: AppTheme.accent, icon: Icons.account_balance_wallet, isMain: true),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: BalanceCard(label: 'كاش', amount: provider.balance.cash,
                        color: AppTheme.cashColor, icon: Icons.money)),
                    const SizedBox(width: 12),
                    Expanded(child: BalanceCard(label: 'إنستاباي', amount: provider.balance.instapay,
                        color: AppTheme.instaPayColor, icon: Icons.payment)),
                    const SizedBox(width: 12),
                    Expanded(child: BalanceCard(label: 'المصروفات', amount: provider.totalExpenses,
                        color: AppTheme.expenseColor, icon: Icons.trending_down)),
                  ]),
                  const SizedBox(height: 24),
                  const SectionHeader(title: 'آخر المصروفات'),
                  const SizedBox(height: 12),
                  if (provider.expenses.isEmpty)
                    Container(
                      height: 150,
                      decoration: BoxDecoration(color: AppTheme.cardBg, borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.divider)),
                      child: const EmptyState(icon: Icons.receipt_long, message: 'لا توجد مصروفات بعد'),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: provider.expenses.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) => _ExpenseItem(
                        expense: provider.expenses[i],
                        onDelete: () => _confirmDelete(context, provider.expenses[i]),
                      ),
                    ),
                ]),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddExpenseSheet(context),
        backgroundColor: AppTheme.accent,
        foregroundColor: AppTheme.primaryDark,
        icon: const Icon(Icons.add),
        label: const Text('إضافة مصروف', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w700)),
      ),
    );
  }

  void _confirmDelete(BuildContext context, Expense expense) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف المصروف'),
        content: const Text('هل تريد حذف هذا المصروف؟ سيتم استرداد المبلغ.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () { Navigator.pop(context); provider.deleteExpense(expense); },
            child: const Text('حذف', style: TextStyle(color: AppTheme.expenseColor)),
          ),
        ],
      ),
    );
  }

  void _showEditBalanceDialog(BuildContext context) {
    final cashCtrl = TextEditingController(text: provider.balance.cash.toStringAsFixed(0));
    final instaCtrl = TextEditingController(text: provider.balance.instapay.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تعديل الرصيد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: cashCtrl, keyboardType: TextInputType.number, textAlign: TextAlign.right,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(labelText: 'رصيد الكاش', suffixText: 'جنيه')),
            const SizedBox(height: 12),
            TextField(controller: instaCtrl, keyboardType: TextInputType.number, textAlign: TextAlign.right,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(labelText: 'رصيد الإنستاباي', suffixText: 'جنيه')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final cash = double.tryParse(cashCtrl.text) ?? 0;
              final instapay = double.tryParse(instaCtrl.text) ?? 0;
              await provider.setInitialBalance(cash: cash, instapay: instapay);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  void _showAddExpenseSheet(BuildContext context) {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: AppTheme.primaryMid,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AddExpenseSheet(provider: provider),
    );
  }
}

// ─── Expense Item ────────────────────────────────────────────────────────────

class _ExpenseItem extends StatelessWidget {
  final Expense expense;
  final VoidCallback onDelete;
  const _ExpenseItem({required this.expense, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final isCash = expense.paymentType == 'cash';
    final color = isCash ? AppTheme.cashColor : AppTheme.instaPayColor;

    return Dismissible(
      key: Key(expense.id),
      direction: DismissDirection.startToEnd,
      background: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(color: AppTheme.expenseColor.withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
        alignment: Alignment.centerLeft,
        child: const Icon(Icons.delete, color: AppTheme.expenseColor),
      ),
      confirmDismiss: (_) async { onDelete(); return false; },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.cardBg, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.divider, width: 0.5),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(isCash ? Icons.money : Icons.payment, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(expense.reason?.isNotEmpty == true ? expense.reason! : 'مصروف عام',
                  style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 4),
              Row(children: [
                Text(formatDate(expense.date), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(4)),
                  child: Text(isCash ? 'كاش' : 'إنستاباي',
                      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
                ),
              ]),
            ],
          )),
          Text('-${formatAmount(expense.amount)}',
              style: const TextStyle(color: AppTheme.expenseColor, fontWeight: FontWeight.w700, fontSize: 16)),
        ]),
      ),
    );
  }
}

// ─── Add Expense Sheet ───────────────────────────────────────────────────────

class _AddExpenseSheet extends StatefulWidget {
  final AppProvider provider;
  const _AddExpenseSheet({required this.provider});

  @override
  State<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<_AddExpenseSheet> {
  final _amountCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  DateTime _date = DateTime.now();
  String _paymentType = 'cash';
  bool _saving = false;

  @override
  void dispose() { _amountCtrl.dispose(); _reasonCtrl.dispose(); super.dispose(); }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(colorScheme: const ColorScheme.dark(primary: AppTheme.accent, surface: AppTheme.primaryMid)),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '')) ?? 0;
    final error = await widget.provider.addExpense(
        amount: amount, reason: _reasonCtrl.text.trim(), date: _date, paymentType: _paymentType);
    if (mounted) {
      setState(() => _saving = false);
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: AppTheme.expenseColor));
      } else {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ تم إضافة المصروف بنجاح')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4,
                decoration: BoxDecoration(color: AppTheme.divider, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            const Text('إضافة مصروف جديد',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
            const SizedBox(height: 20),
            TextFormField(
              controller: _amountCtrl, keyboardType: TextInputType.number, textAlign: TextAlign.right,
              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.w700),
              validator: (v) {
                if (v == null || v.isEmpty) return 'يرجى إدخال المبلغ';
                final p = double.tryParse(v.replaceAll(',', ''));
                if (p == null || p <= 0) return 'مبلغ غير صالح';
                return null;
              },
              decoration: const InputDecoration(labelText: 'المبلغ *', suffixText: 'جنيه'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _reasonCtrl, textAlign: TextAlign.right,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: const InputDecoration(labelText: 'السبب (اختياري)'),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppTheme.cardBg, borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.divider)),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Icon(Icons.calendar_today, color: AppTheme.textSecondary, size: 18),
                  Text(DateFormat('dd/MM/yyyy').format(_date),
                      style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _PayTypeBtn(label: 'كاش', icon: Icons.money, color: AppTheme.cashColor,
                  selected: _paymentType == 'cash', onTap: () => setState(() => _paymentType = 'cash'))),
              const SizedBox(width: 12),
              Expanded(child: _PayTypeBtn(label: 'إنستاباي', icon: Icons.payment, color: AppTheme.instaPayColor,
                  selected: _paymentType == 'instapay', onTap: () => setState(() => _paymentType = 'instapay'))),
            ]),
            const SizedBox(height: 20),
            SizedBox(width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('إضافة المصروف'),
                )),
          ],
        ),
      ),
    );
  }
}

class _PayTypeBtn extends StatelessWidget {
  final String label; final IconData icon; final Color color; final bool selected; final VoidCallback onTap;
  const _PayTypeBtn({required this.label, required this.icon, required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.15) : AppTheme.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? color : AppTheme.divider, width: selected ? 1.5 : 0.5),
        ),
        child: Column(children: [
          Icon(icon, color: selected ? color : AppTheme.textSecondary, size: 22),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(color: selected ? color : AppTheme.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.normal, fontSize: 13)),
        ]),
      ),
    );
  }
}