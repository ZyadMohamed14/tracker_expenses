import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/expense.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  DatabaseHelper._internal();

  Future<Database> get database async {
    _database ??= await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'expense_tracker.db');
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE balance (
        id INTEGER PRIMARY KEY,
        total REAL NOT NULL DEFAULT 0,
        cash REAL NOT NULL DEFAULT 0,
        instapay REAL NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE expenses (
        id TEXT PRIMARY KEY,
        amount REAL NOT NULL,
        reason TEXT,
        date TEXT NOT NULL,
        payment_type TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE loans (
        id TEXT PRIMARY KEY,
        person_name TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        is_returned INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');
    await db.insert('balance', {'id': 1, 'total': 0, 'cash': 0, 'instapay': 0});
  }

  // BALANCE
  Future<Balance> getBalance() async {
    final db = await database;
    final maps = await db.query('balance', where: 'id = ?', whereArgs: [1]);
    if (maps.isEmpty) return Balance(total: 0, cash: 0, instapay: 0);
    return Balance.fromMap(maps.first);
  }

  Future<void> updateBalance(Balance balance) async {
    final db = await database;
    await db.update('balance', balance.toMap(), where: 'id = ?', whereArgs: [1]);
  }

  Future<void> setInitialBalance({required double total, required double cash, required double instapay}) async {
    final db = await database;
    await db.update('balance', {'total': total, 'cash': cash, 'instapay': instapay}, where: 'id = ?', whereArgs: [1]);
  }

  // EXPENSES
  Future<void> insertExpense(Expense expense) async {
    final db = await database;
    await db.insert('expenses', expense.toMap());
  }

  Future<List<Expense>> getAllExpenses() async {
    final db = await database;
    final maps = await db.query('expenses', orderBy: 'date DESC, created_at DESC');
    return maps.map((m) => Expense.fromMap(m)).toList();
  }

  Future<List<Expense>> getExpensesByDateRange(DateTime start, DateTime end) async {
    final db = await database;
    final maps = await db.query(
      'expenses',
      where: 'date >= ? AND date <= ?',
      whereArgs: [start.toIso8601String().substring(0, 10), end.toIso8601String().substring(0, 10)],
      orderBy: 'date DESC, created_at DESC',
    );
    return maps.map((m) => Expense.fromMap(m)).toList();
  }

  Future<double> getTotalExpenses() async {
    final db = await database;
    final result = await db.rawQuery('SELECT SUM(amount) as total FROM expenses');
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<void> deleteExpense(String id) async {
    final db = await database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  // LOANS
  Future<void> insertLoan(Loan loan) async {
    final db = await database;
    await db.insert('loans', loan.toMap());
  }

  Future<List<Loan>> getAllLoans() async {
    final db = await database;
    final maps = await db.query('loans', orderBy: 'date DESC, created_at DESC');
    return maps.map((m) => Loan.fromMap(m)).toList();
  }

  Future<void> markLoanReturned(String id) async {
    final db = await database;
    await db.update('loans', {'is_returned': 1}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteLoan(String id) async {
    final db = await database;
    await db.delete('loans', where: 'id = ?', whereArgs: [id]);
  }
}