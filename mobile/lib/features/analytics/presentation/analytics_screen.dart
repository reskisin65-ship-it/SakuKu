import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/analytics_models.dart';
import '../data/analytics_repository.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key, required this.repository});

  final AnalyticsRepository repository;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  MonthlyAnalyticsData? _monthlyData;
  YearlyAnalyticsData? _yearlyData;
  bool _loadingMonthly = true;
  bool _loadingYearly = true;
  String? _error;

  static const _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const _sliceColors = [
    Color(0xFFEF476F),
    Color(0xFF118AB2),
    Color(0xFF06D6A0),
    Color(0xFFFFD166),
    Color(0xFF8338EC),
    Color(0xFFFF8C42),
    Color(0xFF073B4C),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadMonthly();
    _loadYearly();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadMonthly() async {
    setState(() {
      _loadingMonthly = true;
      _error = null;
    });
    try {
      final data = await widget.repository.getMonthly(
        month: _selectedMonth,
        year: _selectedYear,
      );
      if (!mounted) return;
      setState(() {
        _monthlyData = data;
        _loadingMonthly = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loadingMonthly = false;
      });
    }
  }

  Future<void> _loadYearly() async {
    setState(() {
      _loadingYearly = true;
      _error = null;
    });
    try {
      final data = await widget.repository.getYearly(year: _selectedYear);
      if (!mounted) return;
      setState(() {
        _yearlyData = data;
        _loadingYearly = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loadingYearly = false;
      });
    }
  }

  String _formatRp(double value) {
    final negative = value < 0;
    final digits = value.abs().round().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final idxFromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (idxFromEnd > 1 && idxFromEnd % 3 == 1) {
        buffer.write('.');
      }
    }
    return '${negative ? '-Rp' : 'Rp'}${buffer.toString()}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFBF8F3),
      appBar: AppBar(
        backgroundColor: Color(0xFFFBF8F3),
        elevation: 0,
        title: const Text(
          'Laporan & Analitik',
          style: TextStyle(
            color: AppPalette.darkInk,
            fontWeight: FontWeight.w700,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppPalette.darkInk,
          unselectedLabelColor: Color(0xFF6B7280),
          indicatorColor: Color(0xFFEA4C73),
          tabs: const [
            Tab(text: 'Bulanan (F10)'),
            Tab(text: 'Tahunan (F11)'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildMonthlyTab(), _buildYearlyTab()],
      ),
    );
  }

  Widget _buildMonthlyTab() {
    return RefreshIndicator(
      onRefresh: _loadMonthly,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildMonthYearPicker(),
          const SizedBox(height: 16),
          if (_loadingMonthly)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null && _monthlyData == null)
            _buildErrorBox(_error!, _loadMonthly)
          else if (_monthlyData != null) ...[
            _buildSummaryRow(_monthlyData!.summary),
            const SizedBox(height: 16),
            _buildCategoryPieCard(_monthlyData!),
            const SizedBox(height: 16),
            _buildDailyTrendCard(_monthlyData!),
          ],
        ],
      ),
    );
  }

  Widget _buildYearlyTab() {
    return RefreshIndicator(
      onRefresh: _loadYearly,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildYearOnlyPicker(),
          const SizedBox(height: 16),
          if (_loadingYearly)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null && _yearlyData == null)
            _buildErrorBox(_error!, _loadYearly)
          else if (_yearlyData != null) ...[
            _buildSummaryRow(_yearlyData!.summary),
            const SizedBox(height: 16),
            _buildYearlyBarCard(_yearlyData!),
            const SizedBox(height: 16),
            _buildYearlyMonthlyTable(_yearlyData!),
          ],
        ],
      ),
    );
  }

  Widget _buildMonthYearPicker() {
    final years = List.generate(5, (i) => DateTime.now().year - 2 + i);
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _selectedMonth,
                isExpanded: true,
                items: List.generate(12, (idx) {
                  return DropdownMenuItem(
                    value: idx + 1,
                    child: Text(_monthNames[idx]),
                  );
                }),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedMonth = val);
                    _loadMonthly();
                  }
                },
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _selectedYear,
                isExpanded: true,
                items: years
                    .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedYear = val);
                    _loadMonthly();
                    _loadYearly();
                  }
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildYearOnlyPicker() {
    final years = List.generate(5, (i) => DateTime.now().year - 2 + i);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedYear,
          isExpanded: true,
          items: years
              .map(
                (y) => DropdownMenuItem(
                  value: y,
                  child: Text('Tahun Laporan: $y'),
                ),
              )
              .toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() => _selectedYear = val);
              _loadYearly();
              _loadMonthly();
            }
          },
        ),
      ),
    );
  }

  Widget _buildSummaryRow(AnalyticsSummary summary) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _metricCard(
                label: 'Pendapatan',
                value: _formatRp(summary.totalIncome),
                color: const Color(0xFF0B875B),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _metricCard(
                label: 'Pengeluaran',
                value: _formatRp(summary.totalExpense),
                color: const Color(0xFFD63031),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _metricCard(
          label: 'Selisih Bersih (Net)',
          value: _formatRp(summary.netBalance),
          color: summary.netBalance >= 0
              ? AppPalette.darkInk
              : const Color(0xFFD63031),
        ),
      ],
    );
  }

  Widget _metricCard({
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPieCard(MonthlyAnalyticsData data) {
    final slices = data.expenseByCategory;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pengeluaran per Kategori',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppPalette.darkInk,
            ),
          ),
          const SizedBox(height: 16),
          if (slices.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Belum ada pengeluaran di bulan ini.',
                  style: TextStyle(color: Color(0xFF6B7280)),
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 190,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 38,
                  sections: List.generate(slices.length, (i) {
                    final item = slices[i];
                    final color = _sliceColors[i % _sliceColors.length];
                    return PieChartSectionData(
                      value: item.total,
                      color: color,
                      radius: 52,
                      title: '${item.percentage.toStringAsFixed(0)}%',
                      titleStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (int i = 0; i < slices.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: _sliceColors[i % _sliceColors.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        slices[i].categoryName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      '${_formatRp(slices[i].total)} (${slices[i].percentage}%)',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildDailyTrendCard(MonthlyAnalyticsData data) {
    final points = data.dailyTrend;
    double maxY = 10000;
    for (final p in points) {
      if (p.income > maxY) maxY = p.income;
      if (p.expense > maxY) maxY = p.expense;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tren Arus Kas Harian',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppPalette.darkInk,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Hijau: Pendapatan  |  Merah: Pengeluaran',
            style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxY * 1.15,
                gridData: const FlGridData(show: true, drawVerticalLine: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 5,
                      getTitlesWidget: (val, meta) => Text(
                        '${val.toInt()}',
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: points
                        .map((p) => FlSpot(p.day.toDouble(), p.income))
                        .toList(),
                    isCurved: true,
                    color: const Color(0xFF0B875B),
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                  ),
                  LineChartBarData(
                    spots: points
                        .map((p) => FlSpot(p.day.toDouble(), p.expense))
                        .toList(),
                    isCurved: true,
                    color: const Color(0xFFD63031),
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYearlyBarCard(YearlyAnalyticsData data) {
    final months = data.monthlyBreakdown;
    double maxY = 10000;
    for (final m in months) {
      if (m.income > maxY) maxY = m.income;
      if (m.expense > maxY) maxY = m.expense;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Perbandingan Bulanan (${data.year})',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppPalette.darkInk,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Hijau: Pendapatan  |  Merah: Pengeluaran',
            style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 210,
            child: BarChart(
              BarChartData(
                maxY: maxY * 1.15,
                gridData: const FlGridData(show: true, drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, meta) {
                        final idx = val.toInt();
                        if (idx < 0 || idx >= months.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            months[idx].monthLabel,
                            style: const TextStyle(fontSize: 10),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(months.length, (i) {
                  final m = months[i];
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: m.income,
                        color: const Color(0xFF0B875B),
                        width: 6,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      BarChartRodData(
                        toY: m.expense,
                        color: const Color(0xFFD63031),
                        width: 6,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYearlyMonthlyTable(YearlyAnalyticsData data) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rincian per Bulan',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppPalette.darkInk,
            ),
          ),
          const SizedBox(height: 12),
          for (final m in data.monthlyBreakdown)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    child: Text(
                      m.monthLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '+${_formatRp(m.income)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF0B875B),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '-${_formatRp(m.expense)}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFD63031),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildErrorBox(String message, VoidCallback onRetry) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(message, style: const TextStyle(color: Color(0xFFD63031))),
          const SizedBox(height: 8),
          ElevatedButton(onPressed: onRetry, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}
