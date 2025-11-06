import 'dart:io';

// Transaction history class
class Transaction {
  final DateTime timestamp;
  final String type;
  final double amount;
  final double postBalance;
  final String note;
  Transaction(this.type, this.amount, this.postBalance, {this.note = ''}) : timestamp = DateTime.now();
  @override
  String toString() => '[${timestamp.toIso8601String()}] $type: \$${amount.toStringAsFixed(2)} (bal: \$${postBalance.toStringAsFixed(2)}) ${note.isNotEmpty ? '- $note' : ''}';
}

// ----------- Abstraction (interface) -----------
abstract class InterestBearing {
  double calculateInterest();
}

// ----------- Abstraction (base abstract class) -----------
abstract class BankAccount {
  // ----------- Encapsulation (private fields) -----------
  String _accountNumber;
  String _holderName;
  double _balance;
  final List<Transaction> _transactions = [];

  BankAccount(this._accountNumber, this._holderName, [double initial = 0]) : _balance = initial {
    _transactions.add(Transaction('open', initial, _balance));
  }

  // ----------- Encapsulation (getters/setters) -----------
  String get accountNumber => _accountNumber;
  String get holderName => _holderName;
  set holderName(String name) {
    if (name.trim().isEmpty) throw ArgumentError('Empty name');
    _holderName = name;
  }

  double get balance => _balance;
  List<Transaction> get transactions => List.unmodifiable(_transactions);

  void changeBalance(double delta, String type, {String note = ''}) {
    _balance += delta;
    _transactions.add(Transaction(type, delta.abs(), _balance, note: note));
  }

  // ----------- Polymorphism (can be overridden differently) -----------
  void deposit(double amount) {
    if (amount <= 0) throw ArgumentError('Invalid amount');
    changeBalance(amount, 'deposit');
  }

  // ----------- Abstraction (abstract method) -----------
  void withdraw(double amount);

  void displayInfo() => print('$_accountNumber | $_holderName | \$${_balance.toStringAsFixed(2)}');
}

// ----------- Inheritance -----------
class SavingsAccount extends BankAccount implements InterestBearing {
  static const minBalance = 500.0;
  static const rate = 0.02;
  static const limit = 3;
  int _withdrawals = 0;

  SavingsAccount(String a, String h, [double i = 0]) : super(a, h, i);

  // ----------- Polymorphism (specific withdraw rule) -----------
  @override
  void withdraw(double amount) {
    if (amount <= 0) throw ArgumentError('Invalid amount');
    if (_withdrawals >= limit) throw StateError('Limit exceeded');
    if (balance - amount < 0) throw StateError('Insufficient funds');
    _withdrawals++;
    changeBalance(-amount, 'withdraw');
    if (balance < minBalance) stdout.writeln('Below min balance');
  }

  @override
  double calculateInterest() => balance * rate;
  void reset() => _withdrawals = 0;
}

// ----------- Inheritance -----------
class CheckingAccount extends BankAccount {
  static const fee = 35.0;
  CheckingAccount(String a, String h, [double i = 0]) : super(a, h, i);

  // ----------- Polymorphism (different withdraw behavior) -----------
  @override
  void withdraw(double amount) {
    if (amount <= 0) throw ArgumentError('Invalid amount');
    changeBalance(-amount, 'withdraw');
    if (balance < 0) changeBalance(-fee, 'fee');
  }
}

// ----------- Inheritance -----------
class PremiumAccount extends BankAccount implements InterestBearing {
  static const minBalance = 10000.0;
  static const rate = 0.05;
  PremiumAccount(String a, String h, [double i = 0]) : super(a, h, i);

  @override
  void withdraw(double amount) {
    if (amount <= 0) throw ArgumentError('Invalid amount');
    if (balance - amount < 0) throw StateError('Insufficient funds');
    changeBalance(-amount, 'withdraw');
  }

  @override
  double calculateInterest() => balance * rate;
}

// ----------- Inheritance -----------
class StudentAccount extends BankAccount {
  static const maxBalance = 5000.0;
  StudentAccount(String a, String h, [double i = 0]) : super(a, h, i);

  // ----------- Polymorphism (unique deposit rule) -----------
  @override
  void deposit(double amount) {
    if (amount <= 0) throw ArgumentError('Invalid amount');
    if (balance + amount > maxBalance) throw StateError('Max exceeded');
    super.deposit(amount);
  }

  @override
  void withdraw(double amount) {
    if (amount <= 0) throw ArgumentError('Invalid amount');
    if (balance - amount < 0) throw StateError('Insufficient funds');
    changeBalance(-amount, 'withdraw');
  }
}

class Bank {
  final Map<String, BankAccount> _accounts = {};

  void createAccount(BankAccount a) {
    if (_accounts.containsKey(a.accountNumber)) throw ArgumentError('Exists');
    _accounts[a.accountNumber] = a;
  }

  BankAccount? find(String n) => _accounts[n];

  void transfer(String f, String t, double a) {
    final from = find(f);
    final to = find(t);
    if (from == null || to == null) throw ArgumentError('Not found');
    from.withdraw(a);
    to.deposit(a);
    from.changeBalance(0, 'transfer-out', note: 'to ${to.accountNumber}');
    to.changeBalance(0, 'transfer-in', note: 'from ${from.accountNumber}');
  }

  void report() {
    print('--- Accounts ---');
    for (var a in _accounts.values) {
      a.displayInfo();
    }
  }

  void applyInterest() {
    for (var a in _accounts.values) {
      // ----------- Polymorphism (runtime type check) -----------
      if (a is InterestBearing) {
        var i = (a as InterestBearing).calculateInterest();
        a.deposit(i);
        a.changeBalance(0, 'interest', note: 'Added \$${i.toStringAsFixed(2)}');
      }
      if (a is SavingsAccount) a.reset();
    }
  }

  void history(String n) {
    var a = find(n);
    if (a == null) return print('Not found');
    for (var t in a.transactions) print(t);
  }
}

void main() {
  final bank = Bank();
  final s = SavingsAccount('S1', 'Alice', 1000);
  final c = CheckingAccount('C1', 'Bob', 200);
  final p = PremiumAccount('P1', 'Carol', 15000);
  final st = StudentAccount('ST1', 'Dave', 100);

  bank.createAccount(s);
  bank.createAccount(c);
  bank.createAccount(p);
  bank.createAccount(st);

  s.deposit(200);
  try {
    s.withdraw(100);
    s.withdraw(100);
    s.withdraw(100);
  } catch (e) {
    print(e);
  }

  c.withdraw(250);
  try {
    st.deposit(4900);
  } catch (e) {
    print(e);
  }

  bank.transfer('P1', 'C1', 5000);
  bank.report();
  bank.applyInterest();
  bank.report();
  bank.history('P1');
}
