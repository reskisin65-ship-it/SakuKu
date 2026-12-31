<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\TransactionTemplate;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

final class TransactionTemplateController extends Controller
{
    // Daftar template milik pengguna
    public function index(Request $request): JsonResponse
    {
        $templates = TransactionTemplate::query()
            ->where('user_id', $request->user()->id)
            ->orderBy('name')
            ->get();

        return ApiResponse::success(['templates' => $templates->toArray()]);
    }

    // Simpan template baru
    public function store(Request $request): JsonResponse
    {
        $userId = $request->user()->id;

        $data = $request->validate([
            'name' => ['required', 'string', 'max:50'],
            'type' => ['required', 'in:pendapatan,pengeluaran'],
            'amount' => ['required', 'numeric', 'gt:0'],
            'note' => ['nullable', 'string', 'max:255'],
            // Dompet harus milik pengguna
            'wallet_id' => ['required', Rule::exists('wallets', 'id')
                ->where('user_id', $userId)],
            // Kategori bawaan atau milik sendiri, jenisnya harus cocok
            'category_id' => ['required', Rule::exists('categories', 'id')
                ->where('type', $request->input('type'))
                ->where(fn ($q) => $q->where(fn ($w) => $w
                    ->whereNull('user_id')
                    ->orWhere('user_id', $userId)))],
        ]);

        $template = TransactionTemplate::query()
            ->create($data + ['user_id' => $userId]);

        return ApiResponse::success($template->toArray());
    }

    // Hapus template milik sendiri
    public function destroy(Request $request, int $id): JsonResponse
    {
        TransactionTemplate::query()
            ->where('user_id', $request->user()->id)
            ->findOrFail($id)
            ->delete();

        return ApiResponse::success([]);
    }
}