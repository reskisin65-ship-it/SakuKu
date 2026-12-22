<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\CategoryIndexRequest;
use App\Http\Resources\CategoryResource;
use App\Http\Responses\ApiResponse;
use App\Models\Category;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

final class CategoryController extends Controller
{
    // Menampilkan kategori bawaan dan milik pengguna
    public function index(CategoryIndexRequest $request): JsonResponse
    {
        $categories = Category::query()
            ->where('type', $request->validated('type'))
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
            ->orderBy('name')
            ->get();

        return ApiResponse::success([
            'categories' => CategoryResource::collection($categories)->resolve(),
        ]);
    }

    // Tambah kategori
    public function store(Request $request): JsonResponse
    {
        $type = $request->validate(['type' => ['required', 'in:pendapatan,pengeluaran']])['type'];
        $category = Category::query()->create([
            'user_id' => $request->user()->id,
            'name' => $this->validName($request, $type),
            'type' => $type,
            'is_default' => false,
        ]);

        return ApiResponse::success(CategoryResource::make($category)->resolve());
    }

    // Ubah nama kategori
    public function update(Request $request, int $id): JsonResponse
    {
        $category = $this->owned($request, $id);
        $category->update(['name' => $this->validName($request, $category->type, $id)]);

        return ApiResponse::success(CategoryResource::make($category)->resolve());
    }

    // Hapus, atau arsipkan kalau sudah dipakai
    public function destroy(Request $request, int $id): JsonResponse
    {
        $category = $this->owned($request, $id);

        if ($category->transactions()->exists() || $category->budgets()->exists()) {
            $category->update(['is_archived' => true]);
        } else {
            $category->delete();
        }

        return ApiResponse::success([]);
    }

    // Pengguna hanya boleh mengubah kategorinya sendiri
    private function owned(Request $request, int $id): Category
    {
        return Category::query()->where('user_id', $request->user()->id)->findOrFail($id);
    }

    // Nama wajib diisi dan tidak boleh dobel
    private function validName(Request $request, string $type, ?int $ignore = null): string
    {
        return $request->validate([
            'name' => ['required', 'string', 'max:50', Rule::unique('categories')
                ->where('user_id', $request->user()->id)
                ->where('type', $type)
                ->where('is_archived', false)
                ->ignore($ignore)],
        ], ['name.unique' => 'Nama kategori sudah ada.'])['name'];
    }
}