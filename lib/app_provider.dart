import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/expense.dart';
import 'data_base.dart';


class AppProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final _uuid = const Uuid();

  Balance _balance = Balance(total: 0, cash: 0, instapay: 0);
  List<Expense> _expenses = [];
  List<Loan> _loans = [];
  bool _isLoading = false;
  double _totalExpenses = 0;

  Balance get balance => _balance;
  List<Expense> get expenses => _expenses;
  List<Loan> get loans => _loans;
  bool get isLoading => _isLoading;
  double get totalExpenses => _totalExpenses;
  bool get hasInitialBalance => _balance.total > 0 || _balance.cash > 0 || _balance.instapay > 0;

  Future<void> loadAll() async {
    _isLoading = true;
    notifyListeners();
    _balance = await _db.getBalance();
    _expenses = await _db.getAllExpenses();
    _loans = await _db.getAllLoans();
    _totalExpenses = await _db.getTotalExpenses();
    _isLoading = false;
    notifyListeners();
  }

  Future<String?> setInitialBalance({required double cash, required double instapay}) async {
    if (cash < 0 || instapay < 0) return 'المبالغ يجب أن تكون أكبر من أو تساوي صفر';
    final total = cash + instapay;
    await _db.setInitialBalance(total: total, cash: cash, instapay: instapay);
    _balance = Balance(total: total, cash: cash, instapay: instapay);
    notifyListeners();
    return null;
  }

  Future<String?> addExpense({
    required double amount,
    String? reason,
    required DateTime date,
    required String paymentType,
  }) async {
    if (amount <= 0) return 'المبلغ يجب أن يكون أكبر من صفر';
    if (paymentType == 'cash' && _balance.cash < amount) {
      return 'رصيد الكاش غير كافٍ (المتاح: ${_fmt(_balance.cash)} جنيه)';
    }
    if (paymentType == 'instapay' && _balance.instapay < amount) {
      return 'رصيد الإنستاباي غير كافٍ (المتاح: ${_fmt(_balance.instapay)} جنيه)';
    }

    final expense = Expense(
      id: _uuid.v4(),
      amount: amount,
      reason: reason,
      date: date.toIso8601String().substring(0, 10),
      paymentType: paymentType,
      createdAt: DateTime.now().toIso8601String(),
    );
    await _db.insertExpense(expense);

    final newBalance = Balance(
      total: _balance.total - amount,
      cash: paymentType == 'cash' ? _balance.cash - amount : _balance.cash,
      instapay: paymentType == 'instapay' ? _balance.instapay - amount : _balance.instapay,
    );
    await _db.updateBalance(newBalance);
    _balance = newBalance;
    _expenses.insert(0, expense);
    _totalExpenses += amount;
    notifyListeners();
    return null;
  }

  Future<void> deleteExpense(Expense expense) async {
    final newBalance = Balance(
      total: _balance.total + expense.amount,
      cash: expense.paymentType == 'cash' ? _balance.cash + expense.amount : _balance.cash,
      instapay: expense.paymentType == 'instapay' ? _balance.instapay + expense.amount : _balance.instapay,
    );
    await _db.updateBalance(newBalance);
    await _db.deleteExpense(expense.id);
    _balance = newBalance;
    _expenses.removeWhere((e) => e.id == expense.id);
    _totalExpenses -= expense.amount;
    notifyListeners();
  }

  Future<String?> addLoan({required String personName, required double amount, required DateTime date}) async {
    if (amount <= 0) return 'المبلغ يجب أن يكون أكبر من صفر';
    if (personName.trim().isEmpty) return 'يرجى إدخال اسم الشخص';
    final loan = Loan(
      id: _uuid.v4(),
      personName: personName.trim(),
      amount: amount,
      date: date.toIso8601String().substring(0, 10),
      isReturned: false,
      createdAt: DateTime.now().toIso8601String(),
    );
    await _db.insertLoan(loan);
    _loans.insert(0, loan);
    notifyListeners();
    return null;
  }

  Future<void> markLoanReturned(Loan loan) async {
    if (loan.isReturned) return;
    await _db.markLoanReturned(loan.id);
    final newBalance = Balance(
      total: _balance.total + loan.amount,
      cash: _balance.cash + loan.amount,
      instapay: _balance.instapay,
    );
    await _db.updateBalance(newBalance);
    _balance = newBalance;
    final idx = _loans.indexWhere((l) => l.id == loan.id);
    if (idx != -1) _loans[idx] = loan.copyWith(isReturned: true);
    notifyListeners();
  }

  Future<void> deleteLoan(Loan loan) async {
    await _db.deleteLoan(loan.id);
    _loans.removeWhere((l) => l.id == loan.id);
    notifyListeners();
  }

  Future<List<Expense>> getExpensesByRange(DateTime start, DateTime end) async {
    return await _db.getExpensesByDateRange(start, end);
  }

  String _fmt(double amount) => amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
}