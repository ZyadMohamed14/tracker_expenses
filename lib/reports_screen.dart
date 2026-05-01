import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/expense.dart';
import 'app_provider.dart';
import 'app_theme.dart';
import 'common_widgets.dart';

enum ReportFilter { weekly, monthly, custom }

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportFilter _filter = ReportFilter.monthly;
  DateTime? _customStart;
  DateTime? _customEnd;
  List<Expense> _expenses = [];
  bool _loading = false;

  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => _load()); }

  DateTimeRange _getRange() {
    final now = DateTime.now();
    switch (_filter) {
      case ReportFilter.weekly:
        final start = now.subtract(Duration(days: now.weekday - 1));
        return DateTimeRange(start: DateTime(start.year, start.month, start.day), end: now);
      case ReportFilter.monthly:
        return DateTimeRange(start: DateTime(now.year, now.month, 1), end: now);
      case ReportFilter.custom:
        return DateTimeRange(
          start: _customStart ?? DateTime(now.year, now.month, 1),
          end: _customEnd ?? now,
        );
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final range = _getRange();
    final expenses = await context.read<AppProvider>().getExpensesByRange(range.start, range.end);
    setState(() { _expenses = expenses; _loading = false; });
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context, firstDate: DateTime(2020), lastDate: now,
      initialDateRange: DateTimeRange(start: _customStart ?? DateTime(now.year, now.month, 1), end: _customEnd ?? now),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(colorScheme: const ColorScheme.dark(primary: AppTheme.accent, surface: AppTheme.primaryMid)),
        child: child!,
      ),
    );
    if (range != null) {
      setState(() { _customStart = range.start; _customEnd = range.end; _filter = ReportFilter.custom; });
      _load();
    }
  }

  double get _cash => _expenses.where((e) => e.paymentType == 'cash').fold(0.0, (s, e) => s + e.amount);
  double get _instapay => _expenses.where((e) => e.paymentType == 'instapay').fold(0.0, (s, e) => s + e.amount);
  double get _total => _cash + _instapay;

  @override
  Widget build(BuildContext context) {
    final range = _getRange();
    return Scaffold(
      appBar: AppBar(title: const Text('التقارير')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : CustomScrollView(slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          sliver: SliverList(delegate: SliverChildListDelegate([
            Row(children: [
              _Chip(label: 'أسبوعي', selected: _filter == ReportFilter.weekly,
                  onTap: () { setState(() => _filter = ReportFilter.weekly); _load(); }),
              const SizedBox(width: 8),
              _Chip(label: 'شهري', selected: _filter == ReportFilter.monthly,
                  onTap: () { setState(() => _filter = ReportFilter.monthly); _load(); }),
              const SizedBox(width: 8),
              _Chip(label: 'مخصص', icon: Icons.date_range,
                  selected: _filter == ReportFilter.custom, onTap: _pickRange),
            ]),
            const SizedBox(height: 8),
            Text(
              '${DateFormat('d MMM', 'ar').format(range.start)} — ${DateFormat('d MMM', 'ar').format(range.end)}',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 20),
            if (_expenses.isEmpty)
              Container(height: 200, decoration: BoxDecoration(color: AppTheme.cardBg,
                  borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.divider)),
                  child: const EmptyState(icon: Icons.bar_chart, message: 'لا توجد مصروفات في هذه الفترة'))
            else ...[
              // Summary
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppTheme.primaryMid, AppTheme.primaryLight],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.accent.withOpacity(0.2)),
                ),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('إجمالي المصروفات', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
                    Text('${_expenses.length} عملية', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                  ]),
                  const SizedBox(height: 8),
                  Text('${formatAmount(_total)} جنيه',
                      style: const TextStyle(color: AppTheme.expenseColor, fontSize: 28, fontWeight: FontWeight.w700)),
                ]),
              ),
              const SizedBox(height: 20),
              // Pie chart
              if (_total > 0) Container(
                height: 200, padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppTheme.cardBg, borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.divider, width: 0.5)),
                child: Row(children: [
                  Expanded(child: PieChart(PieChartData(
                    sections: [
                      if (_cash > 0) PieChartSectionData(value: _cash, color: AppTheme.cashColor,
                          title: '${(_cash / _total * 100).toStringAsFixed(0)}%',
                          titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white), radius: 60),
                      if (_instapay > 0) PieChartSectionData(value: _instapay, color: AppTheme.instaPayColor,
                          title: '${(_instapay / _total * 100).toStringAsFixed(0)}%',
                          titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white), radius: 60),
                    ],
                    sectionsSpace: 3, centerSpaceRadius: 30,
                  ))),
                  const SizedBox(width: 16),
                  Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    _Legend(color: AppTheme.cashColor, label: 'كاش'),
                    const SizedBox(height: 12),
                    _Legend(color: AppTheme.instaPayColor, label: 'إنستاباي'),
                  ]),
                ]),
              ),
              const SizedBox(height: 20),
              // Breakdown
              Row(children: [
                Expanded(child: _Breakdown(label: 'إجمالي الكاش', amount: _cash,
                    color: AppTheme.cashColor, icon: Icons.money,
                    count: _expenses.where((e) => e.paymentType == 'cash').length)),
                const SizedBox(width: 12),
                Expanded(child: _Breakdown(label: 'إجمالي الإنستاباي', amount: _instapay,
                    color: AppTheme.instaPayColor, icon: Icons.payment,
                    count: _expenses.where((e) => e.paymentType == 'instapay').length)),
              ]),
              const SizedBox(height: 20),
              const SectionHeader(title: 'تفاصيل العمليات'),
              const SizedBox(height: 12),
              ListView.separated(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                itemCount: _expenses.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _ExpenseRow(expense: _expenses[i]),
              ),
            ],
          ])),
        ),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label; final bool selected; final VoidCallback onTap; final IconData? icon;
  const _Chip({required this.label, required this.selected, required this.onTap, this.icon});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.accent : AppTheme.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppTheme.accent : AppTheme.divider),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: selected ? AppTheme.primaryDark : AppTheme.textSecondary),
            const SizedBox(width: 4),
          ],
          Text(label, style: TextStyle(
              color: selected ? AppTheme.primaryDark : AppTheme.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.normal, fontSize: 13)),
        ]),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color; final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13)),
    ]);
  }
}

class _Breakdown extends StatelessWidget {
  final String label; final double amount; final Color color; final IconData icon; final int count;
  const _Breakdown({required this.label, required this.amount, required this.color, required this.icon, required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppTheme.cardBg, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: color, size: 16), const SizedBox(width: 6),
          Expanded(child: Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11))),
        ]),
        const SizedBox(height: 8),
        Text(formatAmount(amount), style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 18)),
        const Text('جنيه', style: TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
        const SizedBox(height: 4),
        Text('$count عملية', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
      ]),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  final Expense expense;
  const _ExpenseRow({required this.expense});

  @override
  Widget build(BuildContext context) {
    final isCash = expense.paymentType == 'cash';
    final color = isCash ? AppTheme.cashColor : AppTheme.instaPayColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppTheme.cardBg, borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.divider, width: 0.5)),
      child: Row(children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 12),
        Expanded(child: Text(expense.reason?.isNotEmpty == true ? expense.reason! : 'مصروف عام',
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13))),
        Text(formatDate(expense.date), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
        const SizedBox(width: 10),
        Text('${formatAmount(expense.amount)} ج', style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13)),
      ]),
    );
  }
}