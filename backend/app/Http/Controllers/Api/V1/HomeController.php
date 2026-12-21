<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\HomeResource;
use App\Http\Responses\ApiResponse;
use App\Models\Budget;
use App\Models\Transaction;
use App\Models\Wallet;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class HomeController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $current = now('Asia/Jakarta');
        $month = (int) $request->query('month', $current->month);
        $year = (int) $request->query('year', $current->year);

        if ($month < 1 || $month > 12 || $year < 2000 || $year > 2100) {
            throw ValidationException::withMessages([
                'period' => ['Periode bulan atau tahun tidak valid.'],
            ]);
        }

        $user = $request->user()->load('role');
        $start = CarbonImmutable::create($year, $month, 1)->startOfDay();
        $end = $start->endOfMonth()->endOfDay();
        $periodTransactions = Transaction::query()
            ->where('user_id', $user->id)
            ->whereBetween('transaction_date', [$start, $end]);

        $summaryRow = (clone $periodTransactions)
            ->selectRaw(
                <<<'SQL'
                    COALESCE(SUM(CASE WHEN type = ? THEN amount ELSE 0 END), 0) AS income,
                    COALESCE(SUM(CASE WHEN type = ? THEN amount ELSE 0 END), 0) AS expense
                SQL,
                ['pendapatan', 'pengeluaran'],
            )
            ->first();

        $income = (float) $summaryRow->income;
        $expense = (float) $summaryRow->expense;

        $wallets = Wallet::query()
            ->withCalculatedBalance()
            ->where('user_id', $user->id)
            ->where('is_archived', false)
            ->orderBy('name')
            ->get();

        $expenseCategories = DB::table('transactions')
            ->join('categories', 'categories.id', '=', 'transactions.category_id')
            ->where('transactions.user_id', $user->id)
            ->where('transactions.type', 'pengeluaran')
            ->whereBetween('transactions.transaction_date', [$start, $end])
            ->selectRaw(
                <<<'SQL'
                    transactions.category_id,
                    categories.name AS category_name,
                    categories.icon,
                    categories.color,
                    SUM(transactions.amount) AS total
                SQL,
            )
            ->groupBy(
                'transactions.category_id',
                'categories.name',
                'categories.icon',
                'categories.color',
            )
            ->orderByDesc('total')
            ->get();

        $categoryRows = $expenseCategories
            ->map(fn ($row): array => [
                'category_id' => (int) $row->category_id,
                'category_name' => $row->category_name,
                'icon' => $row->icon,
                'color' => $row->color,
                'total' => (float) $row->total,
                'percentage' => $expense > 0
                    ? round((float) $row->total / $expense * 100, 2)
                    : 0,
            ])
            ->all();

        if (count($categoryRows) > 5) {
            $topCategories = array_slice($categoryRows, 0, 5);
            $remaining = array_sum(array_column(
                array_slice($categoryRows, 5),
                'total',
            ));
            $topCategories[] = [
                'category_id' => null,
                'category_name' => 'Lainnya',
                'icon' => null,
                'color' => null,
                'total' => $remaining,
                'percentage' => $expense > 0
                    ? round($remaining / $expense * 100, 2)
                    : 0,
            ];
            $categoryRows = $topCategories;
        }

        $budgets = Budget::query()
            ->withSpent()
            ->with('category')
            ->where('user_id', $user->id)
            ->where('month', $month)
            ->where('year', $year)
            ->get()
            ->map(function (Budget $budget): array {
                $spent = (float) $budget->spent;
                $limit = (float) $budget->amount_limit;
                $percentage = $limit > 0 ? $spent / $limit * 100 : 0;

                return [
                    'id' => $budget->id,
                    'category_name' => $budget->category->name,
                    'amount_limit' => $limit,
                    'spent' => $spent,
                    'remaining' => $limit - $spent,
                    'percentage' => round($percentage, 2),
                    'status' => match (true) {
                        $percentage >= 100 => 'terlampaui',
                        $percentage >= 80 => 'peringatan',
                        default => 'aman',
                    },
                ];
            })
            ->sortByDesc('percentage')
            ->take(3)
            ->values()
            ->all();

        $recentTransactions = Transaction::query()
            ->with(['wallet', 'category'])
            ->where('user_id', $user->id)
            ->orderByDesc('transaction_date')
            ->orderByDesc('id')
            ->limit(5)
            ->get()
            ->map(fn (Transaction $transaction): array => [
                'id' => $transaction->id,
                'type' => $transaction->type,
                'amount' => (float) $transaction->amount,
                'transaction_date' => $transaction->transaction_date
                    ->toIso8601String(),
                'note' => $transaction->note,
                'wallet_name' => $transaction->wallet->name,
                'category_name' => $transaction->category?->name,
            ])
            ->all();

        $data = [
            'user' => [
                'name' => $user->name,
                'email' => $user->email,
                'role' => $user->role->name,
            ],
            'period' => [
                'month' => $month,
                'year' => $year,
            ],
            'total_balance' => (float) $wallets->sum('balance'),
            'wallets' => $wallets->map(fn (Wallet $wallet): array => [
                'id' => $wallet->id,
                'name' => $wallet->name,
                'type' => $wallet->type,
                'balance' => (float) $wallet->balance,
                'icon' => $wallet->icon,
                'color' => $wallet->color,
            ])->all(),
            'summary' => [
                'income' => $income,
                'expense' => $expense,
                'net' => $income - $expense,
            ],
            'expense_by_category' => $categoryRows,
            'budgets' => $budgets,
            'recent_transactions' => $recentTransactions,
        ];

        return ApiResponse::success(
            HomeResource::make($data)->resolve(),
        );
    }
}
