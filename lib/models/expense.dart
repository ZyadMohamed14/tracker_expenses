class Expense {
  final String id;
  final double amount;
  final String? reason;
  final String date;
  final String paymentType;
  final String createdAt;

  Expense({
    required this.id,
    required this.amount,
    this.reason,
    required this.date,
    required this.paymentType,
    required this.createdAt,
  });

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as String,
      amount: (map['amount'] as num).toDouble(),
      reason: map['reason'] as String?,
      date: map['date'] as String,
      paymentType: map['payment_type'] as String,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'amount': amount,
    'reason': reason,
    'date': date,
    'payment_type': paymentType,
    'created_at': createdAt,
  };
}

class Loan {
  final String id;
  final String personName;
  final double amount;
  final String date;
  final bool isReturned;
  final String createdAt;

  Loan({
    required this.id,
    required this.personName,
    required this.amount,
    required this.date,
    required this.isReturned,
    required this.createdAt,
  });

  factory Loan.fromMap(Map<String, dynamic> map) {
    return Loan(
      id: map['id'] as String,
      personName: map['person_name'] as String,
      amount: (map['amount'] as num).toDouble(),
      date: map['date'] as String,
      isReturned: (map['is_returned'] as int) == 1,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'person_name': personName,
    'amount': amount,
    'date': date,
    'is_returned': isReturned ? 1 : 0,
    'created_at': createdAt,
  };

  Loan copyWith({bool? isReturned}) => Loan(
    id: id, personName: personName, amount: amount,
    date: date, isReturned: isReturned ?? this.isReturned, createdAt: createdAt,
  );
}

class Balance {
  final double total;
  final double cash;
  final double instapay;

  Balance({required this.total, required this.cash, required this.instapay});

  factory Balance.fromMap(Map<String, dynamic> map) {
    return Balance(
      total: (map['total'] as num).toDouble(),
      cash: (map['cash'] as num).toDouble(),
      instapay: (map['instapay'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() => {'total': total, 'cash': cash, 'instapay': instapay};

  Balance copyWith({double? total, double? cash, double? instapay}) {
    return Balance(
      total: total ?? this.total,
      cash: cash ?? this.cash,
      instapay: instapay ?? this.instapay,
    );
  }
}