<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\SyncTransactionsRequest;
use App\Http\Responses\ApiResponse;
use App\Models\Budget;
use App\Models\Category;
use App\Models\Transaction;
use App\Models\Wallet;
use App\Services\BudgetThresholdNotifier;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Validator;
use Throwable;

final class TransactionSyncController extends Controller
{
    public function store(
        SyncTransactionsRequest $request,
        BudgetThresholdNotifier $notifier,
    ): JsonResponse {
        $results = [];

        foreach ($request->validated('items') as $item) {
            $results[] = $this->syncItem(
                $request->user()->id,
                $item,
                $notifier,
            );
        }

        return ApiResponse::success(['results' => $results]);
    }

    private function syncItem(
        int $userId,
        mixed $item,
        BudgetThresholdNotifier $notifier,
    ): array {
        if (! is_array($item)) {
            return $this->rejected(null, 'Item transaksi harus berupa objek.');
        }

        $clientUuid = is_string($item['client_uuid'] ?? null)
            ? $item['client_uuid']
            : null;

        $uuidValidator = Validator::make(
            ['client_uuid' => $clientUuid],
            ['client_uuid' => ['required', 'uuid']],
        );

        if ($uuidValidator->fails()) {
            return $this->rejected(
                $clientUuid,
                $uuidValidator->errors()->first(),
            );
        }

        $existing = Transaction::query()
            ->where('user_id', $userId)
            ->where('client_uuid', $clientUuid)
            ->first();

        if ($existing !== null) {
            return $this->existing($clientUuid);
        }

        $validator = Validator::make($item, [
            'wallet_id' => ['required', 'integer'],
            'category_id' => ['required', 'integer'],
            'type' => ['required', 'string', 'in:pendapatan,pengeluaran'],
            'amount' => ['required', 'numeric', 'gt:0'],
            'transaction_date' => ['required', 'date'],
            'note' => ['nullable', 'string'],
        ]);

        if ($validator->fails()) {
            return $this->rejected(
                $clientUuid,
                $validator->errors()->first(),
            );
        }

        $validated = $validator->validated();
        $wallet = Wallet::query()
            ->where('user_id', $userId)
            ->whereKey($validated['wallet_id'])
            ->where('is_archived', false)
            ->first();

        if ($wallet === null) {
            return $this->rejected(
                $clientUuid,
                'Dompet tidak ditemukan atau tidak dapat dipakai.',
            );
        }

        $category = Category::query()
            ->whereKey($validated['category_id'])
            ->where('type', $validated['type'])
            ->where('is_archived', false)
            ->where(function ($query) use ($userId): void {
                $query
                    ->where(function ($defaultQuery): void {
                        $defaultQuery
                            ->whereNull('user_id')
                            ->where('is_default', true);
                    })
                    ->orWhere('user_id', $userId);
            })
            ->first();

        if ($category === null) {
            return $this->rejected(
                $clientUuid,
                'Kategori tidak ditemukan, tidak dapat dipakai, atau jenisnya tidak cocok.',
            );
        }

        try {
            $status = DB::transaction(function () use (
                $userId,
                $clientUuid,
                $validated,
            ): string {
                $existing = Transaction::query()
                    ->where('user_id', $userId)
                    ->where('client_uuid', $clientUuid)
                    ->first();

                if ($existing !== null) {
                    return 'existing';
                }

                Transaction::query()->create([
                    'user_id' => $userId,
                    'wallet_id' => $validated['wallet_id'],
                    'category_id' => $validated['category_id'],
                    'type' => $validated['type'],
                    'amount' => $validated['amount'],
                    'transaction_date' => $validated['transaction_date'],
                    'note' => $validated['note'] ?? null,
                    'client_uuid' => $clientUuid,
                ]);

                return 'created';
            });
        } catch (Throwable $exception) {
            $existing = Transaction::query()
                ->where('user_id', $userId)
                ->where('client_uuid', $clientUuid)
                ->exists();

            if ($existing) {
                return $this->existing($clientUuid);
            }

            Log::warning('Sinkronisasi transaksi gagal.', [
                'exception' => $exception::class,
            ]);

            return $this->rejected(
                $clientUuid,
                'Gagal menyimpan transaksi.',
            );
        }

        if ($status === 'existing') {
            return $this->existing($clientUuid);
        }

        $this->checkBudgets(
            $userId,
            $validated,
            $notifier,
        );

        return [
            'client_uuid' => $clientUuid,
            'status' => 'created',
        ];
    }

    /**
     * @param  array<string, mixed>  $validated
     */
    private function checkBudgets(
        int $userId,
        array $validated,
        BudgetThresholdNotifier $notifier,
    ): void {
        if ($validated['type'] !== 'pengeluaran') {
            return;
        }

        try {
            $date = Carbon::parse($validated['transaction_date']);
            Budget::query()
                ->where('user_id', $userId)
                ->where('category_id', $validated['category_id'])
                ->where('month', $date->month)
                ->where('year', $date->year)
                ->get()
                ->each(fn (Budget $budget) => $notifier->check($budget));
        } catch (Throwable $exception) {
            Log::warning('Pemeriksaan ambang anggaran gagal.', [
                'exception' => $exception::class,
            ]);
        }
    }

    private function existing(string $clientUuid): array
    {
        return [
            'client_uuid' => $clientUuid,
            'status' => 'existing',
        ];
    }

    private function rejected(?string $clientUuid, string $reason): array
    {
        return [
            'client_uuid' => $clientUuid,
            'status' => 'rejected',
            'reason' => $reason,
        ];
    }
}
