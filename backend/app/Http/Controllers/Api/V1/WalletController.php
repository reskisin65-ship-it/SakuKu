<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreWalletRequest;
use App\Http\Requests\TransferWalletRequest;
use App\Http\Requests\UpdateWalletRequest;
use App\Http\Resources\WalletResource;
use App\Http\Responses\ApiResponse;
use App\Models\Transaction;
use App\Models\Wallet;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

final class WalletController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Wallet::query()
            ->withCalculatedBalance()
            ->where('user_id', $request->user()->id);

        if ($request->query('include_archived') !== '1') {
            $query->where('is_archived', false);
        }

        $wallets = $query->orderBy('name')->get();
        $activeBalance = $wallets
            ->where('is_archived', false)
            ->sum('balance');

        return ApiResponse::success([
            'wallets' => WalletResource::collection($wallets)->resolve(),
            'total_balance' => (float) $activeBalance,
        ]);
    }

    public function store(StoreWalletRequest $request): JsonResponse
    {
        $wallet = Wallet::query()->create([
            ...$request->validated(),
            'user_id' => $request->user()->id,
        ]);

        $wallet = $this->findOwnedWallet($request, $wallet->id);

        return ApiResponse::success(
            WalletResource::make($wallet)->resolve(),
            'Dompet berhasil dibuat.',
            201,
        );
    }

    public function show(Request $request, int $id): JsonResponse
    {
        $wallet = $this->findOwnedWallet($request, $id);

        return ApiResponse::success(WalletResource::make($wallet)->resolve());
    }

    public function update(UpdateWalletRequest $request, int $id): JsonResponse
    {
        $wallet = $this->findOwnedWallet($request, $id);
        $validated = $request->validated();

        if (
            array_key_exists('initial_balance', $validated)
            && $wallet->transactions()->exists()
            && round((float) $wallet->initial_balance, 2)
                !== round((float) $validated['initial_balance'], 2)
        ) {
            throw ValidationException::withMessages([
                'initial_balance' => [
                    'Saldo awal tidak dapat diubah setelah dompet memiliki transaksi.',
                ],
            ]);
        }

        $wallet->update($validated);
        $wallet = $this->findOwnedWallet($request, $wallet->id);

        return ApiResponse::success(
            WalletResource::make($wallet)->resolve(),
            'Dompet berhasil diperbarui.',
        );
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $wallet = $this->findOwnedWallet($request, $id);

        if ($wallet->transactions()->exists()) {
            $wallet->update(['is_archived' => true]);
            $wallet = $this->findOwnedWallet($request, $wallet->id);

            return ApiResponse::success(
                WalletResource::make($wallet)->resolve(),
                'Dompet diarsipkan karena sudah memiliki transaksi.',
            );
        }

        $wallet->delete();

        return ApiResponse::success(
            null,
            'Dompet berhasil dihapus.',
        );
    }

    public function archive(Request $request, int $id): JsonResponse
    {
        $wallet = $this->findOwnedWallet($request, $id);
        $wallet->update(['is_archived' => true]);
        $wallet = $this->findOwnedWallet($request, $wallet->id);

        return ApiResponse::success(
            WalletResource::make($wallet)->resolve(),
            'Dompet berhasil diarsipkan.',
        );
    }

    public function unarchive(Request $request, int $id): JsonResponse
    {
        $wallet = $this->findOwnedWallet($request, $id);
        $wallet->update(['is_archived' => false]);
        $wallet = $this->findOwnedWallet($request, $wallet->id);

        return ApiResponse::success(
            WalletResource::make($wallet)->resolve(),
            'Dompet berhasil dibatalkan arsip.',
        );
    }

    public function transfer(TransferWalletRequest $request): JsonResponse
    {
        $validated = $request->validated();

        $fromWallet = $this->findOwnedWallet(
            $request,
            (int) $validated['from_wallet_id'],
        );
        $toWallet = $this->findOwnedWallet(
            $request,
            (int) $validated['to_wallet_id'],
        );

        if ($fromWallet->is_archived) {
            throw ValidationException::withMessages([
                'from_wallet_id' => ['Dompet asal sudah diarsipkan.'],
            ]);
        }

        if ($toWallet->is_archived) {
            throw ValidationException::withMessages([
                'to_wallet_id' => ['Dompet tujuan sudah diarsipkan.'],
            ]);
        }

        $transferGroupId = (string) Str::uuid();

        DB::transaction(function () use (
            $request,
            $fromWallet,
            $toWallet,
            $validated,
            $transferGroupId,
        ): void {
            Transaction::query()->create([
                'user_id' => $request->user()->id,
                'wallet_id' => $fromWallet->id,
                'category_id' => null,
                'type' => 'transfer_keluar',
                'amount' => $validated['amount'],
                'transaction_date' => $validated['transaction_date'],
                'note' => $validated['note'] ?? null,
                'client_uuid' => null,
                'transfer_group_id' => $transferGroupId,
            ]);

            Transaction::query()->create([
                'user_id' => $request->user()->id,
                'wallet_id' => $toWallet->id,
                'category_id' => null,
                'type' => 'transfer_masuk',
                'amount' => $validated['amount'],
                'transaction_date' => $validated['transaction_date'],
                'note' => $validated['note'] ?? null,
                'client_uuid' => null,
                'transfer_group_id' => $transferGroupId,
            ]);
        });

        $fromWallet = $this->findOwnedWallet($request, $fromWallet->id);
        $toWallet = $this->findOwnedWallet($request, $toWallet->id);

        return ApiResponse::success([
            'transfer_group_id' => $transferGroupId,
            'from_wallet' => WalletResource::make($fromWallet)->resolve(),
            'to_wallet' => WalletResource::make($toWallet)->resolve(),
        ], 'Transfer berhasil.');
    }

    private function findOwnedWallet(Request $request, int $id): Wallet
    {
        return Wallet::query()
            ->withCalculatedBalance()
            ->where('user_id', $request->user()->id)
            ->whereKey($id)
            ->firstOrFail();
    }
}
