import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'app_provider.dart';
import 'app_theme.dart';
import 'common_widgets.dart';
import 'models/expense.dart';

class LoansScreen extends StatelessWidget {
  const LoansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final pending = provider.loans.where((l) => !l.isReturned).toList();
        final returned = provider.loans.where((l) => l.isReturned).toList();
        final totalPending = pending.fold(0.0, (s, l) => s + l.amount);

        return Scaffold(
          appBar: AppBar(title: const Text('السُلف')),
          body: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    if (pending.isNotEmpty) ...[
                      _SummaryCard(totalPending: totalPending),
                      const SizedBox(height: 20),
                    ],
                    const SectionHeader(title: 'سُلف قيد الانتظار'),
                    const SizedBox(height: 12),
                    if (pending.isEmpty)
                      Container(
                        height: 120,
                        decoration: BoxDecoration(color: AppTheme.cardBg, borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.divider)),
                        child: const EmptyState(icon: Icons.handshake, message: 'لا توجد سُلف معلقة'),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                        itemCount: pending.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, i) => _LoanItem(
                          loan: pending[i],
                          onReturn: () => _confirmReturn(context, provider, pending[i]),
                          onDelete: () => _confirmDelete(context, provider, pending[i]),
                        ),
                      ),
                    if (returned.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      const SectionHeader(title: 'سُلف مُستردة'),
                      const SizedBox(height: 12),
                      ListView.separated(
                        shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                        itemCount: returned.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, i) => _LoanItem(
                          loan: returned[i], onReturn: null,
                          onDelete: () => _confirmDelete(context, provider, returned[i]),
                        ),
                      ),
                    ],
                  ]),
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddSheet(context, provider),
            backgroundColor: AppTheme.accent, foregroundColor: AppTheme.primaryDark,
            icon: const Icon(Icons.add),
            label: const Text('إضافة سلفة', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w700)),
          ),
        );
      },
    );
  }

  void _confirmReturn(BuildContext context, AppProvider provider, Loan loan) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تأكيد الاسترداد'),
        content: Text('هل تم استرداد سلفة ${loan.personName} بمبلغ ${formatAmount(loan.amount)} جنيه؟\n\nسيتم إضافة المبلغ إلى رصيد الكاش.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await provider.markLoanReturned(loan);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('✅ تم تسجيل الاسترداد وإضافة المبلغ للرصيد')));
            },
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, AppProvider provider, Loan loan) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف السلفة'),
        content: const Text('هل تريد حذف هذه السلفة نهائيًا؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () { Navigator.pop(context); provider.deleteLoan(loan); },
            child: const Text('حذف', style: TextStyle(color: AppTheme.expenseColor)),
          ),
        ],
      ),
    );
  }

  void _showAddSheet(BuildContext context, AppProvider provider) {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: AppTheme.primaryMid,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AddLoanSheet(provider: provider),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final double totalPending;
  const _SummaryCard({required this.totalPending});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [const Color(0xFF2C1810), AppTheme.cardBg],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.orange.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.pending_actions, color: Colors.orange, size: 24),
        ),
        const SizedBox(width: 14),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('إجمالي السُلف المعلقة', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
          const SizedBox(height: 4),
          Text('${formatAmount(totalPending)} جنيه',
              style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.w700, fontSize: 20)),
        ]),
      ]),
    );
  }
}

class _LoanItem extends StatelessWidget {
  final Loan loan;
  final VoidCallback? onReturn;
  final VoidCallback onDelete;
  const _LoanItem({required this.loan, required this.onReturn, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final color = loan.isReturned ? AppTheme.cashColor : Colors.orange;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardBg, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: loan.isReturned ? AppTheme.divider : Colors.orange.withOpacity(0.2), width: 0.5),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
          child: Text(loan.personName.isNotEmpty ? loan.personName[0].toUpperCase() : '?',
              style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 16)),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(loan.personName, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
          const SizedBox(height: 4),
          Row(children: [
            Text(formatDate(loan.date), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(4)),
              child: Text(loan.isReturned ? 'مُستردة' : 'معلقة',
                  style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
            ),
          ]),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(formatAmount(loan.amount), style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 16)),
          const Text('جنيه', style: TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
        ]),
        const SizedBox(width: 8),
        Column(children: [
          if (!loan.isReturned)
            GestureDetector(
              onTap: onReturn,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: AppTheme.cashColor.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.check, color: AppTheme.cashColor, size: 18),
              ),
            ),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: onDelete,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: AppTheme.expenseColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.delete_outline, color: AppTheme.expenseColor, size: 18),
            ),
          ),
        ]),
      ]),
    );
  }
}

class _AddLoanSheet extends StatefulWidget {
  final AppProvider provider;
  const _AddLoanSheet({required this.provider});

  @override
  State<_AddLoanSheet> createState() => _AddLoanSheetState();
}

class _AddLoanSheetState extends State<_AddLoanSheet> {
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() { _nameCtrl.dispose(); _amountCtrl.dispose(); super.dispose(); }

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
    final error = await widget.provider.addLoan(personName: _nameCtrl.text, amount: amount, date: _date);
    if (mounted) {
      setState(() => _saving = false);
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: AppTheme.expenseColor));
      } else {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ تم إضافة السلفة بنجاح')));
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
            const Text('إضافة سلفة جديدة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameCtrl, textAlign: TextAlign.right,
              style: const TextStyle(color: AppTheme.textPrimary),
              validator: (v) => v == null || v.trim().isEmpty ? 'يرجى إدخال اسم الشخص' : null,
              decoration: const InputDecoration(labelText: 'اسم الشخص *', prefixIcon: Icon(Icons.person_outline)),
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 20),
            SizedBox(width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('إضافة السلفة'),
                )),
          ],
        ),
      ),
    );
  }
}