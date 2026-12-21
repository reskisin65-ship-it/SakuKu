<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreBudgetRequest;
use App\Http\Requests\UpdateBudgetRequest;
use App\Http\Resources\BudgetResource;
use App\Http\Responses\ApiResponse;
use App\Models\Budget;
use App\Models\Category;
use App\Services\BudgetThresholdNotifier;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

final class BudgetController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $month = (int) $request->query('month', now()->month);
        $year = (int) $request->query('year', now()->year);

        if ($month < 1 || $month > 12 || $year < 2000 || $year > 2100) {
            throw ValidationException::withMessages([
                'period' => ['Periode bulan atau tahun tidak valid.'],
            ]);
        }

        $budgets = Budget::query()
            ->withSpent()
            ->with('category')
            ->where('user_id', $request->user()->id)
            ->where('month', $month)
            ->where('year', $year)
            ->orderBy('category_id')
            ->get();

        return ApiResponse::success([
            'budgets' => BudgetResource::collection($budgets)->resolve(),
        ]);
    }

    public function store(
        StoreBudgetRequest $request,
        BudgetThresholdNotifier $notifier,
    ): JsonResponse {
        $validated = $request->validated();
        $category = $this->findUsableCategory(
            $request,
            (int) $validated['category_id'],
        );

        if (
            Budget::query()
                ->where('user_id', $request->user()->id)
                ->where('category_id', $category->id)
                ->where('month', $validated['month'])
                ->where('year', $validated['year'])
                ->exists()
        ) {
            throw ValidationException::withMessages([
                'category_id' => [
                    'Anggaran untuk kategori dan periode tersebut sudah ada.',
                ],
            ]);
        }

        try {
            $budget = Budget::query()->create([
                ...$validated,
                'user_id' => $request->user()->id,
            ]);
        } catch (QueryException $exception) {
            if ($exception->getCode() !== '23000') {
                throw $exception;
            }

            throw ValidationException::withMessages([
                'category_id' => [
                    'Anggaran untuk kategori dan periode tersebut sudah ada.',
                ],
            ]);
        }

        $budget = $this->findOwnedBudget(
            $request,
            $budget->id,
            (int) $validated['month'],
            (int) $validated['year'],
        );
        $notifier->check($budget);

        return ApiResponse::success(
            BudgetResource::make($budget)->resolve(),
            'Anggaran berhasil dibuat.',
            201,
        );
    }

    public function update(
        UpdateBudgetRequest $request,
        int $id,
        BudgetThresholdNotifier $notifier,
    ): JsonResponse {
        $budget = $this->findOwnedBudget($request, $id);
        $budget->update($request->validated());
        $budget = $this->findOwnedBudget($request, $budget->id);
        $notifier->check($budget);

        return ApiResponse::success(
            BudgetResource::make($budget)->resolve(),
            'Anggaran berhasil diperbarui.',
        );
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $budget = $this->findOwnedBudget($request, $id);
        $budget->delete();

        return ApiResponse::success(
            null,
            'Anggaran berhasil dihapus.',
        );
    }

    private function findOwnedBudget(
        Request $request,
        int $id,
        ?int $month = null,
        ?int $year = null,
    ): Budget {
        $query = Budget::query()
            ->withSpent()
            ->with('category')
            ->where('user_id', $request->user()->id)
            ->whereKey($id);

        if ($month !== null) {
            $query->where('month', $month);
        }

        if ($year !== null) {
            $query->where('year', $year);
        }

        return $query->firstOrFail();
    }

    private function findUsableCategory(
        Request $request,
        int $categoryId,
    ): Category {
        $category = Category::query()
            ->whereKey($categoryId)
            ->where('type', 'pengeluaran')
            ->where('is_archived', false)
            ->where(function ($query) use ($request): void {
                $query
                    ->where(function ($defaultQuery): void {
                        $defaultQuery
                            ->whereNull('user_id')
                            ->where('is_default', true);
                    })
                    ->orWhere('user_id', $request->user()->id);
            })
            ->first();

        if ($category === null) {
            throw ValidationException::withMessages([
                'category_id' => [
                    'Kategori pengeluaran yang dapat dipakai tidak ditemukan.',
                ],
            ]);
        }

        return $category;
    }
}
