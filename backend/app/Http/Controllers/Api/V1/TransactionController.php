<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Budget;
use App\Models\Category;
use App\Models\Transaction;
use App\Models\Wallet;
use App\Services\BudgetThresholdNotifier;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Throwable;

final class TransactionController extends Controller
{
    // Mengambil daftar transaksi milik user yang sedang login
    public function index(Request $request): JsonResponse
    {
        $userId = $request->user()->id;

        $query = Transaction::query()
            ->with(['wallet', 'category'])
            ->where('user_id', $userId)
            ->orderByDesc('transaction_date')
            ->orderByDesc('id');

        if ($request->filled('type')) {
            $query->where('type', $request->string('type')->toString());
        }

                // F09: filter dompet, kategori, dan rentang tanggal
        if ($request->filled('wallet_id')) {
            $query->where('wallet_id', $request->integer('wallet_id'));
        }

        if ($request->filled('category_id')) {
            $query->where('category_id', $request->integer('category_id'));
        }

        if ($request->filled('from')) {
            $query->whereDate('transaction_date', '>=', $request->string('from')->toString());
        }

        if ($request->filled('to')) {
            $query->whereDate('transaction_date', '<=', $request->string('to')->toString());
        }
        
        $items = $query->limit(100)->get()
            ->map(fn (Transaction $t): array => $this->format($t))
            ->all();

        return ApiResponse::success(['transactions' => $items]);
    }

    // Mengambil detail 1 transaksi berdasarkan ID
    public function show(Request $request, int $id): JsonResponse
    {
        $transaction = Transaction::query()
            ->with(['wallet', 'category'])
            ->where('user_id', $request->user()->id)
            ->find($id);

        if ($transaction === null) {
            return ApiResponse::error('Transaksi tidak ditemukan.', [], 404);
        }

        return ApiResponse::success(['transaction' => $this->format($transaction)]);
    }

    // Menyimpan transaksi baru (F06 Pendapatan & F07 Pengeluaran + Foto Struk)
    public function store(Request $request, BudgetThresholdNotifier $notifier): JsonResponse
    {
        $userId = $request->user()->id;

        // 1. Validasi input dasar dari form Flutter
        $validated = $request->validate([
            'client_uuid' => ['nullable', 'uuid'],
            'type' => ['required', 'string', Rule::in(['pendapatan', 'pengeluaran'])],
            'wallet_id' => ['required', 'integer'],
            'category_id' => ['required', 'integer'],
            'amount' => ['required', 'numeric', 'gt:0'],
            'transaction_date' => ['required', 'date'],
            'note' => ['nullable', 'string', 'max:1000'],
            'receipt' => ['nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ]);

        // Idempotensi: client_uuid yang sama tidak dibuat dua kali,
        // misalnya saat respons hilang lalu antrean offline tersinkron.
        if (! empty($validated['client_uuid'])) {
            $existing = Transaction::query()
                ->where('user_id', $userId)
                ->where('client_uuid', $validated['client_uuid'])
                ->with(['wallet', 'category'])
                ->first();
            if ($existing !== null) {
                return ApiResponse::success(
                    ['transaction' => $this->format($existing)],
                    'Transaksi berhasil disimpan.',
                    201,
                );
            }
        }

        // 2. Foto struk hanya boleh untuk pengeluaran (Aturan F06 & F07)
        if ($validated['type'] === 'pendapatan' && $request->hasFile('receipt')) {
            return ApiResponse::error('Foto struk hanya didukung untuk transaksi pengeluaran.', [], 422);
        }

        // 3. Pastikan dompet milik user ini dan belum diarsipkan
        $wallet = Wallet::query()
            ->where('user_id', $userId)
            ->whereKey($validated['wallet_id'])
            ->where('is_archived', false)
            ->first();

        if ($wallet === null) {
            return ApiResponse::error('Dompet tidak ditemukan atau sudah diarsipkan.', [], 422);
        }

        // 4. Pastikan kategori valid & jenisnya cocok dengan jenis transaksi
        $category = $this->findValidCategory($userId, (int) $validated['category_id'], $validated['type']);
        if ($category === null) {
            return ApiResponse::error('Kategori tidak valid atau jenisnya tidak sesuai.', [], 422);
        }

        // 5. Jika ada foto struk yang diunggah, simpan ke storage/app/public/receipts/{userId}
        $receiptPath = null;
        if ($request->hasFile('receipt')) {
            $receiptPath = $request->file('receipt')->store("receipts/{$userId}", 'public');
        }

        // 6. Simpan transaksi ke database
        $transaction = DB::transaction(function () use ($userId, $validated, $receiptPath): Transaction {
            return Transaction::query()->create([
                'client_uuid' => $validated['client_uuid'] ?? null,
                'user_id' => $userId,
                'wallet_id' => $validated['wallet_id'],
                'category_id' => $validated['category_id'],
                'type' => $validated['type'],
                'amount' => $validated['amount'],
                'transaction_date' => $validated['transaction_date'],
                'note' => $validated['note'] ?? null,
                'receipt_path' => $receiptPath,
            ]);
        });

        // 7. Jika pengeluaran, cek apakah anggaran kategori bulan itu sudah mencapai 80% atau 100%
        if ($transaction->type === 'pengeluaran') {
            $this->notifyBudget(
                $userId,
                (int) $transaction->category_id,
                Carbon::parse($transaction->transaction_date),
                $notifier
            );
        }

        $transaction->load(['wallet', 'category']);

        return ApiResponse::success(
            ['transaction' => $this->format($transaction)],
            'Transaksi berhasil disimpan.',
            201,
        );
    }

    // Mengubah transaksi yang sudah ada (F06 & F07)
    public function update(Request $request, int $id, BudgetThresholdNotifier $notifier): JsonResponse
    {
        $userId = $request->user()->id;

        $transaction = Transaction::query()
            ->where('user_id', $userId)
            ->find($id);

        if ($transaction === null) {
            return ApiResponse::error('Transaksi tidak ditemukan.', [], 404);
        }

        // Lindungi transaksi hasil transfer antar dompet agar tidak diubah lewat form biasa
        if ($transaction->transfer_group_id !== null || ! in_array($transaction->type, ['pendapatan', 'pengeluaran'], true)) {
            return ApiResponse::error('Transaksi transfer antar dompet tidak dapat diubah di sini.', [], 422);
        }

        $validated = $request->validate([
            'client_uuid' => ['nullable', 'uuid'],
            'type' => ['sometimes', 'string', Rule::in(['pendapatan', 'pengeluaran'])],
            'wallet_id' => ['required', 'integer'],
            'category_id' => ['required', 'integer'],
            'amount' => ['required', 'numeric', 'gt:0'],
            'transaction_date' => ['required', 'date'],
            'note' => ['nullable', 'string', 'max:1000'],
            'receipt' => ['nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
            'remove_receipt' => ['nullable', 'boolean'],
        ]);

        $type = $validated['type'] ?? $transaction->type;

        $wallet = Wallet::query()
            ->where('user_id', $userId)
            ->whereKey($validated['wallet_id'])
            ->first();

        if ($wallet === null) {
            return ApiResponse::error('Dompet tidak ditemukan.', [], 422);
        }

        $category = $this->findValidCategory($userId, (int) $validated['category_id'], $type);
        if ($category === null) {
            return ApiResponse::error('Kategori tidak valid atau jenisnya tidak sesuai.', [], 422);
        }

        // Kelola pembaruan foto struk: hapus jika diubah menjadi pendapatan, diminta hapus, atau diganti foto baru
        $receiptPath = $transaction->receipt_path;

        if ($type === 'pendapatan' || $request->boolean('remove_receipt')) {
            if ($receiptPath !== null) {
                Storage::disk('public')->delete($receiptPath);
                $receiptPath = null;
            }
        } elseif ($request->hasFile('receipt')) {
            if ($receiptPath !== null) {
                Storage::disk('public')->delete($receiptPath);
            }
            $receiptPath = $request->file('receipt')->store("receipts/{$userId}", 'public');
        }

        $transaction->update([
            'type' => $type,
            'wallet_id' => $validated['wallet_id'],
            'category_id' => $validated['category_id'],
            'amount' => $validated['amount'],
            'transaction_date' => $validated['transaction_date'],
            'note' => $validated['note'] ?? null,
            'receipt_path' => $receiptPath,
        ]);

        if ($type === 'pengeluaran') {
            $this->notifyBudget(
                $userId,
                (int) $transaction->category_id,
                Carbon::parse($transaction->transaction_date),
                $notifier
            );
        }

        $transaction->load(['wallet', 'category']);

        return ApiResponse::success(
            ['transaction' => $this->format($transaction)],
            'Transaksi berhasil diperbarui.',
        );
    }

    // Menghapus transaksi (F06 & F07)
    public function destroy(Request $request, int $id): JsonResponse
    {
        $userId = $request->user()->id;

        $transaction = Transaction::query()
            ->where('user_id', $userId)
            ->find($id);

        if ($transaction === null) {
            return ApiResponse::error('Transaksi tidak ditemukan.', [], 404);
        }

        if ($transaction->transfer_group_id !== null || ! in_array($transaction->type, ['pendapatan', 'pengeluaran'], true)) {
            return ApiResponse::error('Transaksi transfer antar dompet tidak dapat dihapus di sini.', [], 422);
        }

        if ($transaction->receipt_path !== null) {
            Storage::disk('public')->delete($transaction->receipt_path);
        }

        $transaction->delete();

        return ApiResponse::success(null, 'Transaksi berhasil dihapus.');
    }

    // Mencari kategori yang sah (kategori default dari Admin atau kategori pribadi milik user ini)
    private function findValidCategory(int $userId, int $categoryId, string $type): ?Category
    {
        return Category::query()
            ->whereKey($categoryId)
            ->where('type', $type)
            ->where('is_archived', false)
            ->where(function ($query) use ($userId): void {
                $query
                    ->where(function ($q): void {
                        $q->whereNull('user_id')->where('is_default', true);
                    })
                    ->orWhere('user_id', $userId);
            })
            ->first();
    }

    // Memicu pengecekan notifikasi ambang anggaran 80% / 100%
    private function notifyBudget(int $userId, int $categoryId, Carbon $date, BudgetThresholdNotifier $notifier): void
    {
        try {
            Budget::query()
                ->where('user_id', $userId)
                ->where('category_id', $categoryId)
                ->where('month', $date->month)
                ->where('year', $date->year)
                ->get()
                ->each(fn (Budget $budget) => $notifier->check($budget));
        } catch (Throwable $e) {
            Log::warning('Pemeriksaan ambang anggaran gagal.', ['exception' => $e::class]);
        }
    }

    // Membentuk struktur JSON standar untuk setiap objek transaksi
    private function format(Transaction $t): array
    {
        return [
            'id' => $t->id,
            'type' => $t->type,
            'amount' => (float) $t->amount,
            'transaction_date' => $t->transaction_date->toIso8601String(),
            'note' => $t->note,
            'receipt_path' => $t->receipt_path,
            'receipt_url' => $t->receipt_path !== null ? asset('storage/' . $t->receipt_path) : null,
            'wallet_id' => $t->wallet_id,
            'wallet_name' => $t->wallet?->name,
            'category_id' => $t->category_id,
            'category_name' => $t->category?->name,
            'category_icon' => $t->category?->icon,
            'category_color' => $t->category?->color,
        ];
    }
}