<?php

namespace Tests\Feature;

use App\Http\Responses\ApiResponse;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class AccessMiddlewareTest extends TestCase
{
    use RefreshDatabase;

    public function test_protected_route_without_token_returns_401_json(): void
    {
        $this->registerTestRoutes();

        $response = $this->getJson('/api/v1/test-active');

        $response
            ->assertUnauthorized()
            ->assertJson([
                'success' => false,
                'message' => 'Autentikasi diperlukan.',
            ]);

        $this->assertStringContainsString('"errors":{}', $response->getContent());
    }

    public function test_protected_route_with_invalid_token_returns_401_json(): void
    {
        $this->registerTestRoutes();

        $response = $this->withToken('invalid-token')
            ->getJson('/api/v1/test-active');

        $response
            ->assertUnauthorized()
            ->assertJson([
                'success' => false,
                'message' => 'Autentikasi diperlukan.',
            ]);

        $this->assertStringContainsString('"errors":{}', $response->getContent());
    }

    public function test_active_user_passes_active_user_middleware(): void
    {
        $this->registerTestRoutes();
        $user = User::factory()->create(['is_active' => true]);

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/test-active')
            ->assertOk()
            ->assertExactJson([
                'success' => true,
                'message' => 'Permintaan berhasil.',
                'data' => [
                    'user_id' => $user->id,
                ],
            ]);
    }

    public function test_inactive_user_is_rejected_by_active_user_middleware(): void
    {
        $this->registerTestRoutes();
        $user = User::factory()->inactive()->create();

        $response = $this->withToken($this->createToken($user))
            ->getJson('/api/v1/test-active');

        $response
            ->assertForbidden()
            ->assertJson([
                'success' => false,
                'message' => 'Akses pengguna tidak tersedia.',
            ]);

        $this->assertStringContainsString('"errors":{}', $response->getContent());
    }

    public function test_active_admin_passes_admin_middleware(): void
    {
        $this->registerTestRoutes();
        $admin = User::factory()->admin()->create(['is_active' => true]);

        $this->withToken($this->createToken($admin))
            ->getJson('/api/v1/test-admin')
            ->assertOk()
            ->assertExactJson([
                'success' => true,
                'message' => 'Permintaan berhasil.',
                'data' => [
                    'user_id' => $admin->id,
                ],
            ]);
    }

    public function test_active_pengguna_is_rejected_by_admin_middleware(): void
    {
        $this->registerTestRoutes();
        $user = User::factory()->create(['is_active' => true]);

        $response = $this->withToken($this->createToken($user))
            ->getJson('/api/v1/test-admin');

        $response
            ->assertForbidden()
            ->assertJson([
                'success' => false,
                'message' => 'Akses Administrator diperlukan.',
            ]);

        $this->assertStringContainsString('"errors":{}', $response->getContent());
    }

    private function registerTestRoutes(): void
    {
        Route::get('/api/v1/test-active', fn (Request $request) => ApiResponse::success([
            'user_id' => $request->user()->id,
        ]))->middleware(['auth:sanctum', 'active.user']);

        Route::get('/api/v1/test-admin', fn (Request $request) => ApiResponse::success([
            'user_id' => $request->user()->id,
        ]))->middleware(['auth:sanctum', 'admin']);
    }

    private function createToken(User $user): string
    {
        return $user->createToken('middleware-test')->plainTextToken;
    }
}
