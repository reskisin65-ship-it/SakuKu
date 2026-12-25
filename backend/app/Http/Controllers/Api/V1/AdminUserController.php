<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminUserController extends Controller
{
    public function index(): JsonResponse
    {
        $users = User::query()
            ->with('role:id,name')
            ->withCount('transactions')
            ->orderBy('name')
            ->get()
            ->map(fn (User $user) => $this->present($user));

        return ApiResponse::success(['users' => $users], 'Daftar pengguna berhasil dimuat.');
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $validated = $request->validate([
            'is_active' => ['required', 'boolean'],
        ]);

        $user = User::query()->with('role:id,name')->findOrFail($id);

        if ($user->id === $request->user()->id && ! $validated['is_active']) {
            return ApiResponse::error('Akun sendiri tidak bisa dinonaktifkan.', [], 422);
        }

        $user->forceFill(['is_active' => $validated['is_active']])->save();
        $user->loadCount('transactions');

        return ApiResponse::success(
            $this->present($user),
            $validated['is_active']
                ? 'Akun pengguna diaktifkan kembali.'
                : 'Akun pengguna dinonaktifkan.',
        );
    }

    public function statistics(): JsonResponse
    {
        $now = now();

        return ApiResponse::success([
            'total_users' => User::query()->count(),
            'active_users' => User::query()->where('is_active', true)->count(),
            'inactive_users' => User::query()->where('is_active', false)->count(),
            'new_users_this_month' => User::query()
                ->whereBetween('created_at', [$now->copy()->startOfMonth(), $now->copy()->endOfMonth()])
                ->count(),
            'total_transactions' => Transaction::query()->count(),
            'transactions_this_month' => Transaction::query()
                ->whereBetween('transaction_date', [$now->copy()->startOfMonth(), $now->copy()->endOfMonth()])
                ->count(),
            'total_wallets' => Wallet::query()->count(),
        ], 'Statistik aplikasi berhasil dimuat.');
    }

    private function present(User $user): array
    {
        return [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'photo_url' => $user->photo_url,
            'role' => $user->role?->name,
            'is_active' => (bool) $user->is_active,
            'transactions_count' => (int) ($user->transactions_count ?? 0),
            'last_login_at' => $user->last_login_at?->toIso8601String(),
            'created_at' => $user->created_at?->toIso8601String(),
        ];
    }
}
