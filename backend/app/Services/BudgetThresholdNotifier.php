<?php

namespace App\Services;

use App\Models\Budget;

final readonly class BudgetThresholdNotifier
{
    public function __construct(private FcmNotificationDispatcher $dispatcher) {}

    public function check(Budget $budget): void
    {
        $budget = Budget::query()
            ->withSpent()
            ->whereKey($budget->id)
            ->firstOrFail();

        $limit = (float) $budget->amount_limit;
        $spent = (float) $budget->getAttribute('spent');

        if ($limit <= 0 || $spent <= 0) {
            return;
        }

        $percentage = ($spent / $limit) * 100;

        foreach ([80, 100] as $threshold) {
            if ($percentage < $threshold) {
                continue;
            }

            $this->dispatcher->send(
                $budget->user,
                "budget-warning:{$budget->id}:{$threshold}",
                [
                    'user_id' => $budget->user_id,
                    'budget_id' => $budget->id,
                    'type' => 'budget_warning',
                    'threshold' => $threshold,
                ],
                'Peringatan anggaran',
                "Penggunaan anggaran {$budget->category->name} telah mencapai {$threshold}%.",
                [
                    'type' => 'budget_warning',
                    'budget_id' => (string) $budget->id,
                    'threshold' => (string) $threshold,
                    'route' => 'budget',
                ],
            );
        }
    }
}
