import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/home/data/home_models.dart';

void main() {
  test('HomeModel maps complete response', () {
    final model = HomeModel.fromJson({
      'data': {
        'user': {
          'name': 'Reski',
          'email': 'reski@example.com',
          'role': 'pengguna',
        },
        'period': {'month': 12, 'year': 2026},
        'total_balance': 1500000,
        'wallets': [
          {
            'id': 1,
            'name': 'Tunai',
            'type': 'tunai',
            'balance': 500000,
            'icon': null,
            'color': null,
          },
        ],
        'summary': {'income': 1000000, 'expense': 200000, 'net': 800000},
        'expense_by_category': [],
        'budgets': [],
        'recent_transactions': [],
      },
    });

    expect(model.user.name, 'Reski');
    expect(model.period.month, 12);
    expect(model.totalBalance, 1500000);
    expect(model.wallets.first.name, 'Tunai');
    expect(model.summary.net, 800000);
  });

  test('HomeModel maps empty user response', () {
    final model = HomeModel.fromJson({
      'data': {
        'user': {
          'name': 'Baru',
          'email': 'baru@example.com',
          'role': 'pengguna',
        },
        'period': {'month': 12, 'year': 2026},
        'total_balance': 0,
        'wallets': [],
        'summary': {'income': 0, 'expense': 0, 'net': 0},
        'expense_by_category': [],
        'budgets': [],
        'recent_transactions': [],
      },
    });

    expect(model.wallets, isEmpty);
    expect(model.totalBalance, 0);
    expect(model.summary.net, 0);
  });
}
