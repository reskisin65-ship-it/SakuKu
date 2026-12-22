int _parseInt(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

double _parseDouble(dynamic v, [double fallback = 0]) {
  if (v is double) return v;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? fallback;
  return fallback;
}

class AnalyticsSummary {
  const AnalyticsSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.netBalance,
  });

  final double totalIncome;
  final double totalExpense;
  final double netBalance;

  factory AnalyticsSummary.fromJson(Map<String, dynamic> json) {
    return AnalyticsSummary(
      totalIncome: _parseDouble(json['total_income']),
      totalExpense: _parseDouble(json['total_expense']),
      netBalance: _parseDouble(json['net_balance']),
    );
  }
}

class CategoryExpenseSlice {
  const CategoryExpenseSlice({
    required this.categoryId,
    required this.categoryName,
    required this.total,
    required this.percentage,
    this.categoryIcon,
  });

  final int categoryId;
  final String categoryName;
  final double total;
  final double percentage;
  final String? categoryIcon;

  factory CategoryExpenseSlice.fromJson(Map<String, dynamic> json) {
    return CategoryExpenseSlice(
      categoryId: _parseInt(json['category_id']),
      categoryName: (json['category_name'] ?? 'Lainnya').toString(),
      total: _parseDouble(json['total']),
      percentage: _parseDouble(json['percentage']),
      categoryIcon: json['category_icon']?.toString(),
    );
  }
}

class DailyTrendPoint {
  const DailyTrendPoint({
    required this.day,
    required this.income,
    required this.expense,
  });

  final int day;
  final double income;
  final double expense;

  factory DailyTrendPoint.fromJson(Map<String, dynamic> json) {
    return DailyTrendPoint(
      day: _parseInt(json['day']),
      income: _parseDouble(json['income']),
      expense: _parseDouble(json['expense']),
    );
  }
}

class MonthlyAnalyticsData {
  const MonthlyAnalyticsData({
    required this.month,
    required this.year,
    required this.summary,
    required this.expenseByCategory,
    required this.dailyTrend,
  });

  final int month;
  final int year;
  final AnalyticsSummary summary;
  final List<CategoryExpenseSlice> expenseByCategory;
  final List<DailyTrendPoint> dailyTrend;

  factory MonthlyAnalyticsData.fromJson(Map<String, dynamic> json) {
    final rawSlices = json['expense_by_category'] as List<dynamic>? ?? [];
    final slices = <CategoryExpenseSlice>[];
    for (final item in rawSlices) {
      if (item is Map<String, dynamic>) {
        slices.add(CategoryExpenseSlice.fromJson(item));
      }
    }

    final rawDaily = json['daily_trend'] as List<dynamic>? ?? [];
    final daily = <DailyTrendPoint>[];
    for (final item in rawDaily) {
      if (item is Map<String, dynamic>) {
        daily.add(DailyTrendPoint.fromJson(item));
      }
    }

    return MonthlyAnalyticsData(
      month: _parseInt(json['month']),
      year: _parseInt(json['year']),
      summary: AnalyticsSummary.fromJson(
        json['summary'] as Map<String, dynamic>? ?? {},
      ),
      expenseByCategory: slices,
      dailyTrend: daily,
    );
  }
}

class YearlyMonthPoint {
  const YearlyMonthPoint({
    required this.month,
    required this.monthLabel,
    required this.income,
    required this.expense,
    required this.net,
  });

  final int month;
  final String monthLabel;
  final double income;
  final double expense;
  final double net;

  factory YearlyMonthPoint.fromJson(Map<String, dynamic> json) {
    return YearlyMonthPoint(
      month: _parseInt(json['month']),
      monthLabel: (json['month_label'] ?? '').toString(),
      income: _parseDouble(json['income']),
      expense: _parseDouble(json['expense']),
      net: _parseDouble(json['net']),
    );
  }
}

class YearlyAnalyticsData {
  const YearlyAnalyticsData({
    required this.year,
    required this.summary,
    required this.monthlyBreakdown,
  });

  final int year;
  final AnalyticsSummary summary;
  final List<YearlyMonthPoint> monthlyBreakdown;

  factory YearlyAnalyticsData.fromJson(Map<String, dynamic> json) {
    final rawMonths = json['monthly_breakdown'] as List<dynamic>? ?? [];
    final months = <YearlyMonthPoint>[];
    for (final item in rawMonths) {
      if (item is Map<String, dynamic>) {
        months.add(YearlyMonthPoint.fromJson(item));
      }
    }

    return YearlyAnalyticsData(
      year: _parseInt(json['year']),
      summary: AnalyticsSummary.fromJson(
        json['summary'] as Map<String, dynamic>? ?? {},
      ),
      monthlyBreakdown: months,
    );
  }
}