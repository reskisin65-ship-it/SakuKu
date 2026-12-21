<?php

namespace App\Models;

use Database\Factories\BudgetFactory;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Facades\DB;

class Budget extends Model
{
    /** @use HasFactory<BudgetFactory> */
    use HasFactory;

    protected $fillable = [
        'user_id',
        'category_id',
        'month',
        'year',
        'amount_limit',
    ];

    protected function casts(): array
    {
        return [
            'month' => 'integer',
            'year' => 'integer',
            'amount_limit' => 'decimal:2',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    /**
     * @param  Builder<Budget>  $query
     * @return Builder<Budget>
     */
    public function scopeWithSpent(Builder $query): Builder
    {
        $periodClause = DB::getDriverName() === 'mysql'
            ? 'MONTH(transactions.transaction_date) = budgets.month'
                .' AND YEAR(transactions.transaction_date) = budgets.year'
            : "CAST(strftime('%m', transactions.transaction_date) AS INTEGER)"
                .' = budgets.month'
                ." AND CAST(strftime('%Y', transactions.transaction_date) AS INTEGER)"
                .' = budgets.year';

        return $query
            ->select('budgets.*')
            ->selectRaw(
                <<<SQL
                    COALESCE(
                        (
                            SELECT SUM(transactions.amount)
                            FROM transactions
                            WHERE transactions.user_id = budgets.user_id
                              AND transactions.category_id = budgets.category_id
                              AND transactions.type = ?
                              AND {$periodClause}
                        ),
                        0
                    ) AS spent
                SQL,
                ['pengeluaran'],
            );
    }
}
