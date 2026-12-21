class HomeUser {
  HomeUser({required this.name, required this.email, required this.role});

  factory HomeUser.fromJson(Map<String, dynamic> json) {
    return HomeUser(
      name: json['name'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
    );
  }

  final String name;
  final String email;
  final String role;
}

class HomePeriod {
  HomePeriod({required this.month, required this.year});

  factory HomePeriod.fromJson(Map<String, dynamic> json) {
    return HomePeriod(month: json['month'] as int, year: json['year'] as int);
  }

  final int month;
  final int year;
}

class HomeWallet {
  HomeWallet({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.icon,
    required this.color,
  });

  factory HomeWallet.fromJson(Map<String, dynamic> json) {
    return HomeWallet(
      id: json['id'] as int,
      name: json['name'] as String,
      type: json['type'] as String,
      balance: (json['balance'] as num).toDouble(),
      icon: json['icon'] as String?,
      color: json['color'] as String?,
    );
  }

  final int id;
  final String name;
  final String type;
  final double balance;
  final String? icon;
  final String? color;
}

class HomeSummary {
  HomeSummary({required this.income, required this.expense, required this.net});

  factory HomeSummary.fromJson(Map<String, dynamic> json) {
    return HomeSummary(
      income: (json['income'] as num).toDouble(),
      expense: (json['expense'] as num).toDouble(),
      net: (json['net'] as num).toDouble(),
    );
  }

  final double income;
  final double expense;
  final double net;
}

class HomeExpenseCategory {
  HomeExpenseCategory({
    required this.categoryId,
    required this.categoryName,
    required this.icon,
    required this.color,
    required this.total,
    required this.percentage,
  });

  factory HomeExpenseCategory.fromJson(Map<String, dynamic> json) {
    return HomeExpenseCategory(
      categoryId: json['category_id'] as int?,
      categoryName: json['category_name'] as String,
      icon: json['icon'] as String?,
      color: json['color'] as String?,
      total: (json['total'] as num).toDouble(),
      percentage: (json['percentage'] as num).toDouble(),
    );
  }

  final int? categoryId;
  final String categoryName;
  final String? icon;
  final String? color;
  final double total;
  final double percentage;
}

class HomeBudget {
  HomeBudget({
    required this.id,
    required this.categoryName,
    required this.amountLimit,
    required this.spent,
    required this.remaining,
    required this.percentage,
    required this.status,
  });

  factory HomeBudget.fromJson(Map<String, dynamic> json) {
    return HomeBudget(
      id: json['id'] as int,
      categoryName: json['category_name'] as String,
      amountLimit: (json['amount_limit'] as num).toDouble(),
      spent: (json['spent'] as num).toDouble(),
      remaining: (json['remaining'] as num).toDouble(),
      percentage: (json['percentage'] as num).toDouble(),
      status: json['status'] as String,
    );
  }

  final int id;
  final String categoryName;
  final double amountLimit;
  final double spent;
  final double remaining;
  final double percentage;
  final String status;
}

class HomeTransaction {
  HomeTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.transactionDate,
    required this.note,
    required this.walletName,
    required this.categoryName,
  });

  factory HomeTransaction.fromJson(Map<String, dynamic> json) {
    return HomeTransaction(
      id: json['id'] as int,
      type: json['type'] as String,
      amount: (json['amount'] as num).toDouble(),
      transactionDate: json['transaction_date'] as String,
      note: json['note'] as String?,
      walletName: json['wallet_name'] as String,
      categoryName: json['category_name'] as String?,
    );
  }

  final int id;
  final String type;
  final double amount;
  final String transactionDate;
  final String? note;
  final String walletName;
  final String? categoryName;
}

class HomeModel {
  HomeModel({
    required this.user,
    required this.period,
    required this.totalBalance,
    required this.wallets,
    required this.summary,
    required this.expenseCategories,
    required this.budgets,
    required this.recentTransactions,
  });

  factory HomeModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    return HomeModel(
      user: HomeUser.fromJson(data['user'] as Map<String, dynamic>),
      period: HomePeriod.fromJson(data['period'] as Map<String, dynamic>),
      totalBalance: (data['total_balance'] as num).toDouble(),
      wallets: (data['wallets'] as List<dynamic>)
          .map((item) => HomeWallet.fromJson(item as Map<String, dynamic>))
          .toList(),
      summary: HomeSummary.fromJson(data['summary'] as Map<String, dynamic>),
      expenseCategories: (data['expense_by_category'] as List<dynamic>)
          .map(
            (item) =>
                HomeExpenseCategory.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      budgets: (data['budgets'] as List<dynamic>)
          .map((item) => HomeBudget.fromJson(item as Map<String, dynamic>))
          .toList(),
      recentTransactions: (data['recent_transactions'] as List<dynamic>)
          .map((item) => HomeTransaction.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  final HomeUser user;
  final HomePeriod period;
  final double totalBalance;
  final List<HomeWallet> wallets;
  final HomeSummary summary;
  final List<HomeExpenseCategory> expenseCategories;
  final List<HomeBudget> budgets;
  final List<HomeTransaction> recentTransactions;
}
