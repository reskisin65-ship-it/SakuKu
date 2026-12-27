<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Debt extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'type',
        'person_name',
        'amount',
        'paid_amount',
        'due_date',
        'status',
        'note',
    ];

    protected function casts(): array
    {
        return [
            'amount' => 'float',
            'paid_amount' => 'float',
            'due_date' => 'date:Y-m-d',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function payments(): HasMany
    {
        return $this->hasMany(DebtPayment::class)->orderByDesc('payment_date')->orderByDesc('id');
    }

    public function recalculateStatus(): void
    {
        $totalPaid = (float) $this->payments()->sum('amount');
        $this->paid_amount = min($totalPaid, (float) $this->amount);

        if ($this->paid_amount >= (float) $this->amount) {
            $this->status = 'lunas';
        } elseif ($this->paid_amount > 0) {
            $this->status = 'cicilan';
        } else {
            $this->status = 'belum_lunas';
        }

        $this->save();
    }
}
