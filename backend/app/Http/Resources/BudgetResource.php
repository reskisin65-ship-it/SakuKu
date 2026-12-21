<?php

namespace App\Http\Resources;

use App\Models\Budget;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Budget */
final class BudgetResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $spent = (float) ($this->spent ?? 0);
        $limit = (float) $this->amount_limit;
        $percentage = $limit > 0 ? $spent / $limit * 100 : 0;

        return [
            'id' => $this->id,
            'category_id' => $this->category_id,
            'category_name' => $this->category->name,
            'month' => $this->month,
            'year' => $this->year,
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
    }
}
