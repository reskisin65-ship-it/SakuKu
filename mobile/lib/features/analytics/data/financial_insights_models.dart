double? _optionalDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

int? _optionalInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

String? _optionalString(dynamic value) => value?.toString();

Map<String, dynamic> _map(dynamic value) {
  return value is Map<String, dynamic> ? value : const {};
}

class LargestExpenseCategory {
  const LargestExpenseCategory({
    required this.available,
    required this.reason,
    required this.categoryName,
    required this.amount,
    required this.percentage,
  });

  final bool available;
  final String? reason;
  final String? categoryName;
  final double? amount;
  final double? percentage;

  factory LargestExpenseCategory.fromJson(Map<String, dynamic> json) {
    return LargestExpenseCategory(
      available: json['available'] == true,
      reason: _optionalString(json['reason']),
      categoryName: _optionalString(json['category_name']),
      amount: _optionalDouble(json['amount']),
      percentage: _optionalDouble(json['percentage']),
    );
  }
}

class MonthlyExpenseComparison {
  const MonthlyExpenseComparison({
    required this.available,
    required this.reason,
    required this.currentAmount,
    required this.previousAmount,
    required this.difference,
    required this.percentageChange,
    required this.trend,
  });

  final bool available;
  final String? reason;
  final double? currentAmount;
  final double? previousAmount;
  final double? difference;
  final double? percentageChange;
  final String? trend;

  factory MonthlyExpenseComparison.fromJson(Map<String, dynamic> json) {
    return MonthlyExpenseComparison(
      available: json['available'] == true,
      reason: _optionalString(json['reason']),
      currentAmount: _optionalDouble(json['current_amount']),
      previousAmount: _optionalDouble(json['previous_amount']),
      difference: _optionalDouble(json['difference']),
      percentageChange: _optionalDouble(json['percentage_change']),
      trend: _optionalString(json['trend']),
    );
  }
}

class DailyExpenseAverage {
  const DailyExpenseAverage({
    required this.available,
    required this.reason,
    required this.amount,
    required this.elapsedDays,
  });

  final bool available;
  final String? reason;
  final double? amount;
  final int? elapsedDays;

  factory DailyExpenseAverage.fromJson(Map<String, dynamic> json) {
    return DailyExpenseAverage(
      available: json['available'] == true,
      reason: _optionalString(json['reason']),
      amount: _optionalDouble(json['amount']),
      elapsedDays: _optionalInt(json['elapsed_days']),
    );
  }
}

class MonthEndExpenseForecast {
  const MonthEndExpenseForecast({
    required this.available,
    required this.reason,
    required this.amount,
    required this.daysInMonth,
  });

  final bool available;
  final String? reason;
  final double? amount;
  final int? daysInMonth;

  factory MonthEndExpenseForecast.fromJson(Map<String, dynamic> json) {
    return MonthEndExpenseForecast(
      available: json['available'] == true,
      reason: _optionalString(json['reason']),
      amount: _optionalDouble(json['amount']),
      daysInMonth: _optionalInt(json['days_in_month']),
    );
  }
}

class SafeDailySpending {
  const SafeDailySpending({
    required this.available,
    required this.reason,
    required this.amount,
    required this.remainingBudget,
    required this.daysRemaining,
  });

  final bool available;
  final String? reason;
  final double? amount;
  final double? remainingBudget;
  final int? daysRemaining;

  factory SafeDailySpending.fromJson(Map<String, dynamic> json) {
    return SafeDailySpending(
      available: json['available'] == true,
      reason: _optionalString(json['reason']),
      amount: _optionalDouble(json['amount']),
      remainingBudget: _optionalDouble(json['remaining_budget']),
      daysRemaining: _optionalInt(json['days_remaining']),
    );
  }
}

class HighestExpenseDay {
  const HighestExpenseDay({
    required this.available,
    required this.reason,
    required this.date,
    required this.amount,
  });

  final bool available;
  final String? reason;
  final String? date;
  final double? amount;

  factory HighestExpenseDay.fromJson(Map<String, dynamic> json) {
    return HighestExpenseDay(
      available: json['available'] == true,
      reason: _optionalString(json['reason']),
      date: _optionalString(json['date']),
      amount: _optionalDouble(json['amount']),
    );
  }
}

class FinancialInsightsData {
  const FinancialInsightsData({
    required this.month,
    required this.year,
    required this.hasExpenses,
    required this.largestCategory,
    required this.monthComparison,
    required this.dailyAverage,
    required this.monthEndForecast,
    required this.safeDailySpending,
    required this.highestExpenseDay,
  });

  final int month;
  final int year;
  final bool hasExpenses;
  final LargestExpenseCategory largestCategory;
  final MonthlyExpenseComparison monthComparison;
  final DailyExpenseAverage dailyAverage;
  final MonthEndExpenseForecast monthEndForecast;
  final SafeDailySpending safeDailySpending;
  final HighestExpenseDay highestExpenseDay;

  factory FinancialInsightsData.fromJson(Map<String, dynamic> json) {
    final period = _map(json['period']);
    final insights = _map(json['insights']);

    return FinancialInsightsData(
      month: _optionalInt(period['month']) ?? 0,
      year: _optionalInt(period['year']) ?? 0,
      hasExpenses: json['has_expenses'] == true,
      largestCategory: LargestExpenseCategory.fromJson(
        _map(insights['largest_category']),
      ),
      monthComparison: MonthlyExpenseComparison.fromJson(
        _map(insights['month_comparison']),
      ),
      dailyAverage: DailyExpenseAverage.fromJson(
        _map(insights['daily_average']),
      ),
      monthEndForecast: MonthEndExpenseForecast.fromJson(
        _map(insights['month_end_forecast']),
      ),
      safeDailySpending: SafeDailySpending.fromJson(
        _map(insights['safe_daily_spending']),
      ),
      highestExpenseDay: HighestExpenseDay.fromJson(
        _map(insights['highest_expense_day']),
      ),
    );
  }
}
