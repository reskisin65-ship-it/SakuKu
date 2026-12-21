<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\CategoryIndexRequest;
use App\Http\Resources\CategoryResource;
use App\Http\Responses\ApiResponse;
use App\Models\Category;
use Illuminate\Http\JsonResponse;

final class CategoryController extends Controller
{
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
}
