class BudgetModel {
  BudgetModel({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.month,
    required this.year,
    required this.amountLimit,
    required this.spent,
    required this.remaining,
    required this.percentage,
    required this.status,
  });

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    return BudgetModel(
      id: json['id'] as int,
      categoryId: json['category_id'] as int,
      categoryName: json['category_name'] as String,
      month: json['month'] as int,
      year: json['year'] as int,
      amountLimit: (json['amount_limit'] as num).toDouble(),
      spent: (json['spent'] as num).toDouble(),
      remaining: (json['remaining'] as num).toDouble(),
      percentage: (json['percentage'] as num).toDouble(),
      status: json['status'] as String,
    );
  }

  final int id;
  final int categoryId;
  final String categoryName;
  final int month;
  final int year;
  final double amountLimit;
  final double spent;
  final double remaining;
  final double percentage;
  final String status;
}

class CategoryModel {
  CategoryModel({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
    required this.isDefault,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] as int,
      name: json['name'] as String,
      type: json['type'] as String,
      icon: json['icon'] as String?,
      color: json['color'] as String?,
      isDefault: json['is_default'] as bool,
    );
  }

  final int id;
  final String name;
  final String type;
  final String? icon;
  final String? color;
  final bool isDefault;
}

class BudgetListResult {
  BudgetListResult({required this.budgets});

  factory BudgetListResult.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    final items = data['budgets'] as List<dynamic>;
    return BudgetListResult(
      budgets: items
          .map((item) => BudgetModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  final List<BudgetModel> budgets;
}

class CategoryListResult {
  CategoryListResult({required this.categories});

  factory CategoryListResult.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    final items = data['categories'] as List<dynamic>;
    return CategoryListResult(
      categories: items
          .map((item) => CategoryModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  final List<CategoryModel> categories;
}
