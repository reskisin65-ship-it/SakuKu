<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Debt;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

final class DebtController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $userId = $request->user()->id;

        $query = Debt::query()
            ->with('payments')
            ->where('user_id', $userId);

        if ($request->filled('type') && in_array($request->query('type'), ['utang', 'piutang'], true)) {
            $query->where('type', $request->query('type'));
        }

        if ($request->filled('status') && in_array($request->query('status'), ['belum_lunas', 'cicilan', 'lunas'], true)) {
            $query->where('status', $request->query('status'));
        }

        $debts = $query
            ->orderByRaw("CASE WHEN status = 'lunas' THEN 1 ELSE 0 END ASC")
            ->orderByRaw('due_date IS NULL ASC')
            ->orderBy('due_date')
            ->orderByDesc('id')
            ->get();

        $allUserDebts = Debt::query()->where('user_id', $userId)->get();
        $totalUtang = 0.0;
        $sisaUtang = 0.0;
        $totalPiutang = 0.0;
        $sisaPiutang = 0.0;

        foreach ($allUserDebts as $item) {
            $remaining = max(0.0, (float) $item->amount - (float) $item->paid_amount);
            if ($item->type === 'utang') {
                $totalUtang += (float) $item->amount;
                $sisaUtang += $remaining;
            } else {
                $totalPiutang += (float) $item->amount;
                $sisaPiutang += $remaining;
            }
        }

        return ApiResponse::success([
            'summary' => [
                'total_utang' => $totalUtang,
                'sisa_utang' => $sisaUtang,
                'total_piutang' => $totalPiutang,
                'sisa_piutang' => $sisaPiutang,
            ],
            'debts' => $debts->map(fn (Debt $debt) => $this->formatDebt($debt))->values()->all(),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'type' => ['required', Rule::in(['utang', 'piutang'])],
            'person_name' => ['required', 'string', 'max:120'],
            'amount' => ['required', 'numeric', 'min:1', 'max:999999999999.99'],
            'due_date' => ['nullable', 'date'],
            'note' => ['nullable', 'string', 'max:1000'],
        ]);

        $debt = Debt::create([
            'user_id' => $request->user()->id,
            'type' => $validated['type'],
            'person_name' => trim($validated['person_name']),
            'amount' => $validated['amount'],
            'paid_amount' => 0,
            'due_date' => $validated['due_date'] ?? null,
            'status' => 'belum_lunas',
            'note' => $validated['note'] ?? null,
        ]);

        $debt->load('payments');

        return ApiResponse::success([
            'debt' => $this->formatDebt($debt),
        ], 'Catatan utang/piutang berhasil ditambahkan.', 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $debt = Debt::query()
            ->where('user_id', $request->user()->id)
            ->findOrFail($id);

        $validated = $request->validate([
            'type' => ['sometimes', Rule::in(['utang', 'piutang'])],
            'person_name' => ['sometimes', 'string', 'max:120'],
            'amount' => ['sometimes', 'numeric', 'min:1', 'max:999999999999.99'],
            'due_date' => ['nullable', 'date'],
            'note' => ['nullable', 'string', 'max:1000'],
        ]);

        if (isset($validated['amount']) && (float) $validated['amount'] < (float) $debt->paid_amount) {
            return ApiResponse::error('Nominal total tidak boleh lebih kecil dari jumlah yang sudah dibayar.', 422);
        }

        if (isset($validated['person_name'])) {
            $validated['person_name'] = trim($validated['person_name']);
        }

        $debt->fill($validated);
        $debt->save();
        $debt->recalculateStatus();
        $debt->load('payments');

        return ApiResponse::success([
            'debt' => $this->formatDebt($debt),
        ], 'Catatan berhasil diperbarui.');
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $debt = Debt::query()
            ->where('user_id', $request->user()->id)
            ->findOrFail($id);

        $debt->delete();

        return ApiResponse::success(null, 'Catatan berhasil dihapus.');
    }

    public function storePayment(Request $request, int $id): JsonResponse
    {
        $debt = Debt::query()
            ->where('user_id', $request->user()->id)
            ->findOrFail($id);

        $remaining = max(0.0, (float) $debt->amount - (float) $debt->paid_amount);
        if ($remaining <= 0 || $debt->status === 'lunas') {
            return ApiResponse::error('Catatan ini sudah lunas.', 422);
        }

        $validated = $request->validate([
            'amount' => ['required', 'numeric', 'min:1', 'max:' . $remaining],
            'payment_date' => ['nullable', 'date'],
            'note' => ['nullable', 'string', 'max:255'],
        ]);

        DB::transaction(function () use ($debt, $validated) {
            $debt->payments()->create([
                'amount' => $validated['amount'],
                'payment_date' => $validated['payment_date'] ?? now()->toDateString(),
                'note' => $validated['note'] ?? null,
            ]);
            $debt->recalculateStatus();
        });

        $debt->load('payments');

        return ApiResponse::success([
            'debt' => $this->formatDebt($debt),
        ], 'Pembayaran cicilan berhasil dicatat.');
    }

    public function settle(Request $request, int $id): JsonResponse
    {
        $debt = Debt::query()
            ->where('user_id', $request->user()->id)
            ->findOrFail($id);

        $remaining = max(0.0, (float) $debt->amount - (float) $debt->paid_amount);
        if ($remaining <= 0 || $debt->status === 'lunas') {
            return ApiResponse::error('Catatan ini sudah berstatus lunas.', 422);
        }

        DB::transaction(function () use ($debt, $remaining) {
            $debt->payments()->create([
                'amount' => $remaining,
                'payment_date' => now()->toDateString(),
                'note' => 'Pelunasan penuh',
            ]);
            $debt->recalculateStatus();
        });

        $debt->load('payments');

        return ApiResponse::success([
            'debt' => $this->formatDebt($debt),
        ], 'Catatan ditandai lunas.');
    }

    private function formatDebt(Debt $debt): array
    {
        $remaining = max(0.0, (float) $debt->amount - (float) $debt->paid_amount);

        return [
            'id' => $debt->id,
            'type' => $debt->type,
            'person_name' => $debt->person_name,
            'amount' => (float) $debt->amount,
            'paid_amount' => (float) $debt->paid_amount,
            'remaining_amount' => $remaining,
            'due_date' => $debt->due_date?->format('Y-m-d'),
            'status' => $debt->status,
            'note' => $debt->note,
            'payments' => $debt->payments->map(fn ($p) => [
                'id' => $p->id,
                'amount' => (float) $p->amount,
                'payment_date' => $p->payment_date?->format('Y-m-d'),
                'note' => $p->note,
            ])->values()->all(),
            'created_at' => $debt->created_at?->toISOString(),
        ];
    }
}
