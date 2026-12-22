<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Transaction;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AnalyticsController extends Controller
{
    /**
     * F10: Dashboard Bulanan Detail
     * GET /api/v1/analytics/monthly?month=12&year=2026
     */
    public function monthly(Request $request): JsonResponse
    {
        $user = $request->user();
        $month = (int) $request->query('month', now()->month);
        $year = (int) $request->query('year', now()->year);

        $start = Carbon::create($year, $month, 1)->startOfMonth();
        $end = $start->copy()->endOfMonth();

        // Ambil transaksi bulan berjalan (kecualikan transfer antar dompet)
        $transactions = Transaction::with(['category:id,name,icon'])
            ->where('user_id', $user->id)
            ->whereIn('type', ['pendapatan', 'pengeluaran'])
            ->whereBetween('transaction_date', [$start, $end])
            ->get();

        $totalIncome = (float) $transactions
            ->where('type', 'pendapatan')
            ->sum('amount');

        $totalExpense = (float) $transactions
            ->where('type', 'pengeluaran')
            ->sum('amount');

        // Rincian pengeluaran per kategori untuk Pie Chart (F10)
        $expenseByCategory = $transactions
            ->where('type', 'pengeluaran')
            ->groupBy('category_id')
            ->map(function ($items) use ($totalExpense) {
                $first = $items->first();
                $amount = (float) $items->sum('amount');
                $percentage = $totalExpense > 0
                    ? round(($amount / $totalExpense) * 100, 1)
                    : 0;

                return [
                    'category_id' => $first->category_id,
                    'category_name' => $first->category?->name ?? 'Lainnya',
                    'category_icon' => $first->category?->icon,
                    'total' => $amount,
                    'percentage' => $percentage,
                ];
            })
            ->sortByDesc('total')
            ->values();

        // Tren arus kas harian (tanggal 1 s/d akhir bulan) untuk Line/Bar Chart
        $daysInMonth = $start->daysInMonth;
        $daily = [];
        for ($day = 1; $day <= $daysInMonth; $day++) {
            $dayItems = $transactions->filter(
                fn (Transaction $t) => (int) $t->transaction_date->day === $day
            );

            $daily[] = [
                'day' => $day,
                'income' => (float) $dayItems->where('type', 'pendapatan')->sum('amount'),
                'expense' => (float) $dayItems->where('type', 'pengeluaran')->sum('amount'),
            ];
        }

        return response()->json([
            'status' => 'success',
            'data' => [
                'month' => $month,
                'year' => $year,
                'summary' => [
                    'total_income' => $totalIncome,
                    'total_expense' => $totalExpense,
                    'net_balance' => $totalIncome - $totalExpense,
                ],
                'expense_by_category' => $expenseByCategory,
                'daily_trend' => $daily,
            ],
        ]);
    }

    /**
     * F11: Dashboard Tahunan
     * GET /api/v1/analytics/yearly?year=2026
     */
    public function yearly(Request $request): JsonResponse
    {
        $user = $request->user();
        $year = (int) $request->query('year', now()->year);

        $start = Carbon::create($year, 1, 1)->startOfYear();
        $end = $start->copy()->endOfYear();

        $transactions = Transaction::where('user_id', $user->id)
            ->whereIn('type', ['pendapatan', 'pengeluaran'])
            ->whereBetween('transaction_date', [$start, $end])
            ->get();

        $totalIncome = (float) $transactions
            ->where('type', 'pendapatan')
            ->sum('amount');

        $totalExpense = (float) $transactions
            ->where('type', 'pengeluaran')
            ->sum('amount');

        $monthNames = [
            1 => 'Jan', 2 => 'Feb', 3 => 'Mar', 4 => 'Apr',
            5 => 'Mei', 6 => 'Jun', 7 => 'Jul', 8 => 'Agu',
            9 => 'Sep', 10 => 'Okt', 11 => 'Nov', 12 => 'Des',
        ];

        $monthlyBreakdown = [];
        for ($m = 1; $m <= 12; $m++) {
            $monthItems = $transactions->filter(
                fn (Transaction $t) => (int) $t->transaction_date->month === $m
            );

            $income = (float) $monthItems->where('type', 'pendapatan')->sum('amount');
            $expense = (float) $monthItems->where('type', 'pengeluaran')->sum('amount');

            $monthlyBreakdown[] = [
                'month' => $m,
                'month_label' => $monthNames[$m],
                'income' => $income,
                'expense' => $expense,
                'net' => $income - $expense,
            ];
        }

        return response()->json([
            'status' => 'success',
            'data' => [
                'year' => $year,
                'summary' => [
                    'total_income' => $totalIncome,
                    'total_expense' => $totalExpense,
                    'net_balance' => $totalIncome - $totalExpense,
                ],
                'monthly_breakdown' => $monthlyBreakdown,
            ],
        ]);
    }
}