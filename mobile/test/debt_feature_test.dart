import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/debts/data/debt_models.dart';
import 'package:sakuku/features/debts/data/debt_repository.dart';
import 'package:sakuku/features/debts/presentation/debt_list_screen.dart';

class _FakeDebtRepository extends DebtRepository {
  @override
  Future<DebtListResponse> fetchDebts(
    String token, {
    String? type,
    String? status,
  }) async {
    return DebtListResponse(
      summary: const DebtSummary(
        totalUtang: 500000,
        sisaUtang: 300000,
        totalPiutang: 200000,
        sisaPiutang: 200000,
      ),
      debts: [
        DebtItem.fromJson({
          'id': 1,
          'type': 'utang',
          'person_name': 'Budi Santoso',
          'amount': 500000,
          'paid_amount': 200000,
          'remaining_amount': 300000,
          'due_date': '2026-12-31',
          'status': 'cicilan',
          'note': 'Pinjaman bayar kos',
          'payments': [
            {
              'id': 10,
              'amount': 200000,
              'payment_date': '2026-12-27',
              'note': 'Cicilan 1',
            },
          ],
        }),
      ],
    );
  }
}

void main() {
  testWidgets('DebtListScreen renders summary, item, installment history, and action buttons', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DebtListScreen(
          token: 'dummy-token',
          repository: _FakeDebtRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Utang & Piutang'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Cicilan'), findsOneWidget);
    expect(find.text('Bayar Cicilan'), findsOneWidget);
    expect(find.text('Tandai Lunas'), findsOneWidget);
    expect(find.text('Riwayat Pembayaran:'), findsOneWidget);
  });
}
