<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Budget;
use App\Models\Transaction;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

final class InsightsController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $now = now('Asia/Jakarta');
        $month = (int) $request->query('month', $now->month);
        $year = (int) $request->query('year', $now->year);

        if ($month < 1 || $month > 12 || $year < 2000 || $year > 2100) {
            throw ValidationException::withMessages([
                'period' => ['Periode bulan atau tahun tidak valid.'],
            ]);
        }

        $userId = $request->user()->id;
        $start = CarbonImmutable::create(
            $year,
            $month,
            1,
            0,
            0,
            0,
            'Asia/Jakarta',
        )->startOfDay();
        $end = $start->endOfMonth()->endOfDay();
        $expenses = Transaction::query()
            ->with('category:id,name')
            ->where('user_id', $userId)
            ->where('type', 'pengeluaran')
            ->whereBetween('transaction_date', [$start, $end])
            ->get(['id', 'category_id', 'amount', 'transaction_date']);
        $expenseTotal = round((float) $expenses->sum('amount'), 2);
        $hasExpenses = $expenses->isNotEmpty();

        $categoryTotals = $expenses
            ->groupBy(fn (Transaction $transaction): int => $transaction->category_id ?? 0)
            ->map(function ($items): array {
                /** @var Transaction $first */
                $first = $items->first();

                return [
                    'category_id' => $first->category_id,
                    'category_name' => $first->category?->name ?? 'Lainnya',
                    'amount' => round((float) $items->sum('amount'), 2),
                ];
            })
            ->sort(function (array $left, array $right): int {
                $amountOrder = $right['amount'] <=> $left['amount'];

                return $amountOrder !== 0
                    ? $amountOrder
                    : strcmp($left['category_name'], $right['category_name']);
            })
            ->first();

        $largestCategoryAvailable = $hasExpenses && $categoryTotals !== null;

        $previousStart = $start->subMonth();
        $previousEnd = $previousStart->endOfMonth()->endOfDay();
        $previousExpenseTotal = round((float) Transaction::query()
            ->where('user_id', $userId)
            ->where('type', 'pengeluaran')
            ->whereBetween('transaction_date', [$previousStart, $previousEnd])
            ->sum('amount'), 2);
        $comparisonAvailable = $hasExpenses && $previousExpenseTotal > 0;
        $difference = $comparisonAvailable
            ? round($expenseTotal - $previousExpenseTotal, 2)
            : null;

        $currentMonth = CarbonImmutable::now('Asia/Jakarta')->startOfMonth();
        $isCurrentMonth = $start->equalTo($currentMonth);
        $isPastMonth = $start->lessThan($currentMonth);
        $daysInMonth = $start->daysInMonth;
        $elapsedDays = $isCurrentMonth
            ? (int) $now->day
            : ($isPastMonth ? $daysInMonth : 0);
        $averageAvailable = $hasExpenses && $elapsedDays > 0;
        $unroundedDailyAverage = $averageAvailable
            ? $expenseTotal / $elapsedDays
            : null;
        $dailyAverage = $unroundedDailyAverage === null
            ? null
            : round($unroundedDailyAverage, 2);

        $budgets = Budget::query()
            ->withSpent()
            ->where('user_id', $userId)
            ->where('month', $month)
            ->where('year', $year)
            ->get();
        $hasBudgets = $budgets->isNotEmpty();
        $budgetRemaining = $hasBudgets
            ? round(
                (float) $budgets->sum('amount_limit')
                    - (float) $budgets->sum('spent'),
                2,
            )
            : null;
        $daysRemaining = $isCurrentMonth
            ? $daysInMonth - (int) $now->day + 1
            : null;
        $safeDailyAvailable = $hasBudgets && $isCurrentMonth;
        $safeDailyAmount = $safeDailyAvailable
            ? round(max(0, $budgetRemaining) / $daysRemaining, 2)
            : null;

        $dailyTotals = $expenses
            ->groupBy(
                fn (Transaction $transaction): string => $transaction->transaction_date
                    ->toDateString(),
            )
            ->map(fn ($items): float => round((float) $items->sum('amount'), 2))
            ->sortKeys();
        $highestExpenseDay = null;
        foreach ($dailyTotals as $date => $amount) {
            if (
                $highestExpenseDay === null
                || $amount > $highestExpenseDay['amount']
            ) {
                $highestExpenseDay = [
                    'date' => $date,
                    'amount' => $amount,
                ];
            }
        }

        return ApiResponse::success([
            'period' => [
                'month' => $month,
                'year' => $year,
            ],
            'has_expenses' => $hasExpenses,
            'insights' => [
                'largest_category' => [
                    'available' => $largestCategoryAvailable,
                    'reason' => $hasExpenses ? null : 'no_expenses',
                    'category_name' => $largestCategoryAvailable
                        ? $categoryTotals['category_name']
                        : null,
                    'amount' => $largestCategoryAvailable
                        ? $categoryTotals['amount']
                        : null,
                    'percentage' => $largestCategoryAvailable
                        ? round($categoryTotals['amount'] / $expenseTotal * 100, 2)
                        : null,
                ],
                'month_comparison' => [
                    'available' => $comparisonAvailable,
                    'reason' => match (true) {
                        ! $hasExpenses => 'no_expenses',
                        $previousExpenseTotal <= 0 => 'no_comparison',
                        default => null,
                    },
                    'current_amount' => $hasExpenses ? $expenseTotal : null,
                    'previous_amount' => $previousExpenseTotal > 0
                        ? $previousExpenseTotal
                        : null,
                    'difference' => $difference,
                    'percentage_change' => $comparisonAvailable
                        ? round($difference / $previousExpenseTotal * 100, 2)
                        : null,
                    'trend' => $difference === null
                        ? null
                        : match (true) {
                            $difference > 0 => 'up',
                            $difference < 0 => 'down',
                            default => 'unchanged',
                        },
                ],
                'daily_average' => [
                    'available' => $averageAvailable,
                    'reason' => match (true) {
                        ! $hasExpenses => 'no_expenses',
                        $elapsedDays === 0 => 'period_not_started',
                        default => null,
                    },
                    'amount' => $dailyAverage,
                    'elapsed_days' => $elapsedDays,
                ],
                'month_end_forecast' => [
                    'available' => $averageAvailable,
                    'reason' => match (true) {
                        ! $hasExpenses => 'no_expenses',
                        $elapsedDays === 0 => 'period_not_started',
                        default => null,
                    },
                    'amount' => $dailyAverage === null
                        ? null
                        : round($unroundedDailyAverage * $daysInMonth, 2),
                    'days_in_month' => $daysInMonth,
                ],
                'safe_daily_spending' => [
                    'available' => $safeDailyAvailable,
                    'reason' => match (true) {
                        ! $hasBudgets => 'no_budget',
                        ! $isCurrentMonth => $isPastMonth
                            ? 'period_ended'
                            : 'period_not_started',
                        $budgetRemaining <= 0 => 'budget_exceeded',
                        default => null,
                    },
                    'amount' => $safeDailyAmount,
                    'remaining_budget' => $budgetRemaining === null
                        ? null
                        : max(0, $budgetRemaining),
                    'days_remaining' => $daysRemaining,
                ],
                'highest_expense_day' => [
                    'available' => $highestExpenseDay !== null,
                    'reason' => $hasExpenses ? null : 'no_expenses',
                    'date' => $highestExpenseDay['date'] ?? null,
                    'amount' => $highestExpenseDay['amount'] ?? null,
                ],
            ],
        ]);
    }
}
