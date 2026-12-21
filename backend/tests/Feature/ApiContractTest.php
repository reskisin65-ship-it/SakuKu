<?php

namespace Tests\Feature;

use App\Http\Responses\ApiResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class ApiContractTest extends TestCase
{
    public function test_success_response_uses_the_shared_contract(): void
    {
        Route::get('/api/v1/test-success', fn () => ApiResponse::success([
            'status' => 'ok',
        ], 'Berhasil.'));

        $this->getJson('/api/v1/test-success')
            ->assertOk()
            ->assertExactJson([
                'success' => true,
                'message' => 'Berhasil.',
                'data' => [
                    'status' => 'ok',
                ],
            ]);
    }

    public function test_api_route_not_found_uses_the_shared_error_contract(): void
    {
        $response = $this->getJson('/api/v1/route-yang-tidak-ada');

        $response
            ->assertNotFound()
            ->assertJson([
                'success' => false,
                'message' => 'Route API tidak ditemukan.',
            ]);

        $this->assertStringContainsString('"errors":{}', $response->getContent());
    }

    public function test_validation_failure_uses_the_shared_error_contract(): void
    {
        Route::post('/api/v1/test-validation', function (Request $request) {
            $request->validate([
                'email' => ['required', 'email'],
            ]);

            return ApiResponse::success();
        });

        $this->postJson('/api/v1/test-validation', [])
            ->assertUnprocessable()
            ->assertJson([
                'success' => false,
                'message' => 'Data permintaan tidak valid.',
                'errors' => [
                    'email' => [
                        'The email field is required.',
                    ],
                ],
            ]);
    }

    public function test_authentication_failure_uses_the_shared_error_contract(): void
    {
        Route::get('/api/v1/test-auth', fn () => ApiResponse::success())
            ->middleware('auth:sanctum');

        $response = $this->getJson('/api/v1/test-auth');

        $response
            ->assertUnauthorized()
            ->assertJson([
                'success' => false,
                'message' => 'Autentikasi diperlukan.',
            ]);

        $this->assertStringContainsString('"errors":{}', $response->getContent());
    }
}
