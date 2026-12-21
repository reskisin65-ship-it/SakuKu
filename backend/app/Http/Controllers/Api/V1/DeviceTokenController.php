<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\DeleteDeviceTokenRequest;
use App\Http\Requests\StoreDeviceTokenRequest;
use App\Http\Responses\ApiResponse;
use App\Models\DeviceToken;
use Illuminate\Http\JsonResponse;

final class DeviceTokenController extends Controller
{
    public function store(StoreDeviceTokenRequest $request): JsonResponse
    {
        $validated = $request->validated();

        DeviceToken::query()->updateOrCreate(
            ['token' => $validated['token']],
            [
                'user_id' => $request->user()->id,
                'platform' => $validated['platform'],
                'last_seen_at' => now(),
            ],
        );

        return ApiResponse::success(
            null,
            'Token perangkat berhasil didaftarkan.',
        );
    }

    public function destroy(DeleteDeviceTokenRequest $request): JsonResponse
    {
        DeviceToken::query()
            ->where('user_id', $request->user()->id)
            ->where('token', $request->validated('token'))
            ->delete();

        return ApiResponse::success(
            null,
            'Token perangkat berhasil dihapus.',
        );
    }
}
