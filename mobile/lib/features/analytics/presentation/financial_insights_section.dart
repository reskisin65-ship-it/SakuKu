import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/finance_widgets.dart';
import '../../wallet/data/wallet_format.dart';
import '../data/financial_insights_models.dart';

class FinancialInsightsSection extends StatelessWidget {
  const FinancialInsightsSection({
    super.key,
    required this.data,
    required this.loading,
    required this.error,
    required this.hidden,
    required this.onRetry,
  });

  final FinancialInsightsData? data;
  final bool loading;
  final String? error;
  final bool hidden;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FinanceSectionHeading(title: 'Wawasan Keuangan'),
        const SizedBox(height: 10),
        if (loading)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Memuat wawasan keuangan...'),
                  ],
                ),
              ),
            ),
          )
        else if (error != null || data == null)
          Card(
            child: FinanceEmptyState(
              icon: Icons.insights_outlined,
              title: 'Wawasan belum tersedia.',
              description: error,
              action: TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Muat ulang'),
              ),
            ),
          )
        else if (!data!.hasExpenses)
          const Card(
            child: FinanceEmptyState(
              icon: Icons.insights_outlined,
              title: 'Belum ada pengeluaran pada periode ini.',
              description:
                  'Catat pengeluaran untuk melihat wawasan keuanganmu.',
            ),
          )
        else
          _insightCard(context, data!),
      ],
    );
  }

  Widget _insightCard(BuildContext context, FinancialInsightsData insights) {
    final largest = insights.largestCategory;
    final largestName = largest.categoryName;
    final largestAmount = largest.amount;
    final largestPercentage = largest.percentage;
    final comparison = insights.monthComparison;
    final safeDaily = insights.safeDailySpending;
    final highestDay = insights.highestExpenseDay;
    final highestDayDate = highestDay.date;
    final highestDayAmount = highestDay.amount;
    final safeDailyText = switch (safeDaily.reason) {
      'no_budget' => 'Belum ada anggaran bulan ini.',
      'budget_exceeded' => 'Anggaran terlampaui; sisa aman ${_money(0)}.',
      'period_ended' => 'Periode ini sudah berakhir.',
      'period_not_started' => 'Periode ini belum dimulai.',
      _ when safeDaily.available => '${_money(safeDaily.amount)} per hari',
      _ => 'Belum tersedia.',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            _InsightTile(
              icon: Icons.category_outlined,
              title: 'Kategori pengeluaran terbesar',
              subtitle:
                  largest.available &&
                      largestName != null &&
                      largestAmount != null &&
                      largestPercentage != null
                  ? '$largestName · ${_money(largestAmount)} · '
                        '${largestPercentage.toStringAsFixed(1)}% dari total'
                  : 'Belum tersedia.',
              color: AppPalette.pinkBlock,
            ),
            _divider(),
            _InsightTile(
              icon: Icons.compare_arrows_rounded,
              title: 'Perbandingan dengan bulan lalu',
              subtitle: _comparisonText(comparison),
              color: AppPalette.purpleDeep,
            ),
            _divider(),
            _InsightTile(
              icon: Icons.today_outlined,
              title: 'Rata-rata pengeluaran harian',
              subtitle: insights.dailyAverage.available
                  ? '${_money(insights.dailyAverage.amount)} per hari'
                  : 'Belum tersedia.',
              color: AppPalette.tealBlock,
            ),
            _divider(),
            _InsightTile(
              icon: Icons.trending_up_rounded,
              title: 'Perkiraan pengeluaran sampai akhir bulan',
              subtitle: insights.monthEndForecast.available
                  ? _money(insights.monthEndForecast.amount)
                  : 'Belum tersedia.',
              color: AppPalette.orangeBlock,
            ),
            _divider(),
            _InsightTile(
              icon: Icons.savings_outlined,
              title: 'Sisa aman per hari',
              subtitle: safeDailyText,
              color: AppPalette.blueInk,
            ),
            _divider(),
            _InsightTile(
              icon: Icons.calendar_month_outlined,
              title: 'Hari dengan pengeluaran terbesar',
              subtitle: highestDay.available &&
                      highestDayDate != null &&
                      highestDayAmount != null
                  ? '${_formatDate(highestDayDate)} · '
                        '${_money(highestDayAmount)}'
                  : 'Belum tersedia.',
              color: AppPalette.roseInk,
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() => const Divider(height: 1, indent: 68);

  String _comparisonText(MonthlyExpenseComparison comparison) {
    final difference = comparison.difference;
    final percentageChange = comparison.percentageChange;
    if (comparison.reason == 'no_comparison') {
      return 'Belum ada pembanding bulan lalu.';
    }
    if (!comparison.available ||
        difference == null ||
        percentageChange == null) {
      return 'Belum tersedia.';
    }
    if (comparison.trend == 'unchanged') {
      return 'Sama dengan bulan lalu.';
    }

    final direction = comparison.trend == 'up' ? 'Naik' : 'Turun';
    return '$direction ${_money(difference.abs())} '
        '(${percentageChange.abs().toStringAsFixed(1)}%) '
        'dari bulan lalu.';
  }

  String _money(double? amount) {
    if (hidden) return hiddenBalance;
    return amount == null ? '—' : formatRupiah(amount);
  }

  String _formatDate(String value) {
    final parts = value.split('-');
    if (parts.length != 3) return value;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        foregroundColor: color,
        child: Icon(icon),
      ),
      title: Text(title, style: Theme.of(context).textTheme.titleSmall),
      subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
    );
  }
}
