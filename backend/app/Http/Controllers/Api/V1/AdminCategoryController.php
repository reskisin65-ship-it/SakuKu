<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\CategoryResource;
use App\Http\Responses\ApiResponse;
use App\Models\Category;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

final class AdminCategoryController extends Controller
{
    // Daftar kategori bawaan untuk Admin, termasuk yang terarsip
    public function index(Request $request): JsonResponse
    {
        $type = $request->validate([
            'type' => ['required', 'in:pendapatan,pengeluaran'],
        ])['type'];

        $categories = Category::query()
            ->whereNull('user_id')
            ->where('is_default', true)
            ->where('type', $type)
            ->orderBy('is_archived')
            ->orderBy('name')
            ->get();

        return ApiResponse::success([
            'categories' => CategoryResource::collection($categories)->resolve(),
        ]);
    }

    // Tambah kategori bawaan baru, langsung tersedia untuk semua pengguna
    public function store(Request $request): JsonResponse
    {
        $data = $this->validated($request);

        $category = Category::query()->create([
            'user_id' => null,
            'name' => $data['name'],
            'type' => $data['type'],
            'icon' => $data['icon'] ?? null,
            'color' => $data['color'] ?? null,
            'is_default' => true,
            'is_archived' => false,
        ]);

        return ApiResponse::success(CategoryResource::make($category)->resolve());
    }

    // Ubah nama, ikon, warna, atau aktifkan kembali kategori bawaan
    public function update(Request $request, int $id): JsonResponse
    {
        $category = $this->defaultCategory($id);
        $data = $this->validated($request, $category);

        $category->update([
            'name' => $data['name'],
            'icon' => $data['icon'] ?? $category->icon,
            'color' => $data['color'] ?? $category->color,
            'is_archived' => $data['is_archived'] ?? $category->is_archived,
        ]);

        return ApiResponse::success(CategoryResource::make($category)->resolve());
    }

    // Hapus, atau arsipkan kalau sudah dipakai transaksi/anggaran pengguna
    public function destroy(int $id): JsonResponse
    {
        $category = $this->defaultCategory($id);

        if ($category->transactions()->exists() || $category->budgets()->exists()) {
            $category->update(['is_archived' => true]);
        } else {
            $category->delete();
        }

        return ApiResponse::success([]);
    }

    private function defaultCategory(int $id): Category
    {
        return Category::query()
            ->whereNull('user_id')
            ->where('is_default', true)
            ->findOrFail($id);
    }

    /**
     * @return array{name: string, type: string, icon?: ?string, color?: ?string, is_archived?: bool}
     */
    private function validated(Request $request, ?Category $category = null): array
    {
        $type = $category?->type ?? $request->input('type');

        return $request->validate([
            'name' => ['required', 'string', 'max:50', Rule::unique('categories')
                ->whereNull('user_id')
                ->where('is_default', true)
                ->where('type', $type)
                ->where('is_archived', false)
                ->ignore($category?->id)],
            'type' => $category === null
                ? ['required', 'in:pendapatan,pengeluaran']
                : ['sometimes', 'in:'.$category->type],
            'icon' => ['sometimes', 'nullable', 'string', 'max:50'],
            'color' => ['sometimes', 'nullable', 'string', 'max:20'],
            'is_archived' => ['sometimes', 'boolean'],
        ], ['name.unique' => 'Nama kategori bawaan sudah ada.']);
    }
}
