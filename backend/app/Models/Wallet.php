<?php

namespace App\Models;

use Database\Factories\WalletFactory;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Wallet extends Model
{
    /** @use HasFactory<WalletFactory> */
    use HasFactory;

    protected $fillable = [
        'user_id',
        'name',
        'type',
        'initial_balance',
        'icon',
        'color',
        'is_archived',
    ];

    protected function casts(): array
    {
        return [
            'initial_balance' => 'decimal:2',
            'is_archived' => 'boolean',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function transactions(): HasMany
    {
        return $this->hasMany(Transaction::class);
    }

    /**
     * @param  Builder<Wallet>  $query
     * @return Builder<Wallet>
     */
    public function scopeWithCalculatedBalance(Builder $query): Builder
    {
        return $query
            ->select('wallets.*')
            ->selectRaw(
                <<<'SQL'
                    wallets.initial_balance + COALESCE(
                        (
                            SELECT SUM(
                                CASE
                                    WHEN transactions.type IN (?, ?) THEN transactions.amount
                                    WHEN transactions.type IN (?, ?) THEN -transactions.amount
                                    ELSE 0
                                END
                            )
                            FROM transactions
                            WHERE transactions.wallet_id = wallets.id
                        ),
                        0
                    ) AS balance
                SQL,
                [
                    'pendapatan',
                    'transfer_masuk',
                    'pengeluaran',
                    'transfer_keluar',
                ],
            );
    }
}
