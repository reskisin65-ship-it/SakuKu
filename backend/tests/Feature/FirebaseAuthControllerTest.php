<?php

namespace Tests\Feature;

use App\Contracts\FirebaseTokenVerifier;
use App\Exceptions\InvalidFirebaseTokenException;
use App\Models\Role;
use App\Models\User;
use App\Services\FirebaseIdentity;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class FirebaseAuthControllerTest extends TestCase
{
    use RefreshDatabase;

    public function test_empty_id_token_returns_422(): void
    {
        $this->postJson('/api/v1/auth/firebase', [
            'id_token' => '',
        ])
            ->assertUnprocessable()
            ->assertJson([
                'success' => false,
                'message' => 'Data permintaan tidak valid.',
            ]);
    }

    public function test_invalid_firebase_token_returns_401(): void
    {
        $this->bindVerifier(new FakeFirebaseTokenVerifier(
            new InvalidFirebaseTokenException(),
        ));

        $response = $this->postJson('/api/v1/auth/firebase', [
            'id_token' => 'invalid-token',
        ]);

        $response
            ->assertUnauthorized()
            ->assertJson([
                'success' => false,
                'message' => 'Firebase ID Token tidak valid.',
            ]);

        $this->assertStringContainsString('"errors":{}', $response->getContent());
    }

    public function test_firebase_login_rate_limit_returns_429_json(): void
    {
        $this->bindVerifier(new FakeFirebaseTokenVerifier(
            new InvalidFirebaseTokenException(),
        ));

        for ($attempt = 0; $attempt < 10; $attempt++) {
            $this->postJson('/api/v1/auth/firebase', [
                'id_token' => 'invalid-token',
            ])
                ->assertUnauthorized();
        }

        $response = $this->postJson('/api/v1/auth/firebase', [
            'id_token' => 'invalid-token',
        ]);

        $response
            ->assertStatus(429)
            ->assertJson([
                'success' => false,
                'message' => 'Terlalu banyak permintaan.',
            ]);

        $this->assertStringContainsString('"errors":{}', $response->getContent());
    }

    public function test_new_user_receives_pengguna_role_and_sanctum_token(): void
    {
        Role::factory()->pengguna()->create();
        $this->bindVerifier(new FakeFirebaseTokenVerifier(
            new FirebaseIdentity(
                uid: 'firebase-new-user',
                email: 'pengguna@example.com',
                name: 'Pengguna Baru',
                photoUrl: 'https://example.com/photo.jpg',
            ),
        ));

        $response = $this->postJson('/api/v1/auth/firebase', [
            'id_token' => 'valid-token',
        ]);

        $response
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Login berhasil.',
                'data' => [
                    'token_type' => 'Bearer',
                    'user' => [
                        'name' => 'Pengguna Baru',
                        'email' => 'pengguna@example.com',
                        'photo_url' => 'https://example.com/photo.jpg',
                        'currency' => 'IDR',
                        'role' => 'pengguna',
                        'is_active' => true,
                    ],
                ],
            ])
            ->assertJsonStructure([
                'data' => [
                    'access_token',
                    'token_type',
                    'user' => [
                        'id',
                        'name',
                        'email',
                        'photo_url',
                        'currency',
                        'role',
                        'is_active',
                    ],
                ],
            ]);

        $this->assertDatabaseHas('users', [
            'firebase_uid' => 'firebase-new-user',
            'email' => 'pengguna@example.com',
            'currency' => 'IDR',
            'is_active' => true,
        ]);
        $this->assertDatabaseCount('personal_access_tokens', 1);
    }

    public function test_admin_email_receives_admin_role(): void
    {
        Role::factory()->admin()->create();
        config(['firebase.admin_email' => 'admin@example.com']);
        $this->bindVerifier(new FakeFirebaseTokenVerifier(
            new FirebaseIdentity(
                uid: 'firebase-admin',
                email: 'admin@example.com',
                name: 'Admin',
                photoUrl: null,
            ),
        ));

        $this->postJson('/api/v1/auth/firebase', [
            'id_token' => 'valid-token',
        ])
            ->assertOk()
            ->assertJsonPath('data.user.role', 'admin');
    }

    public function test_repeated_login_does_not_create_duplicate_user(): void
    {
        Role::factory()->pengguna()->create();
        $identity = new FirebaseIdentity(
            uid: 'firebase-repeat',
            email: 'repeat@example.com',
            name: 'Repeat',
            photoUrl: null,
        );
        $this->bindVerifier(new FakeFirebaseTokenVerifier($identity));

        $this->postJson('/api/v1/auth/firebase', [
            'id_token' => 'valid-token',
        ])
            ->assertOk();

        $this->postJson('/api/v1/auth/firebase', [
            'id_token' => 'valid-token',
        ])
            ->assertOk();

        $this->assertDatabaseCount('users', 1);
        $this->assertDatabaseCount('personal_access_tokens', 2);
    }

    public function test_inactive_user_is_rejected_without_new_token(): void
    {
        $user = User::factory()->inactive()->create([
            'firebase_uid' => 'firebase-inactive',
            'email' => 'inactive@example.com',
        ]);
        $this->bindVerifier(new FakeFirebaseTokenVerifier(
            new FirebaseIdentity(
                uid: 'firebase-inactive',
                email: 'inactive@example.com',
                name: 'Inactive',
                photoUrl: null,
            ),
        ));

        $response = $this->postJson('/api/v1/auth/firebase', [
            'id_token' => 'valid-token',
        ]);

        $response
            ->assertForbidden()
            ->assertJson([
                'success' => false,
                'message' => 'Akun pengguna tidak aktif.',
            ]);

        $this->assertStringContainsString('"errors":{}', $response->getContent());

        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->assertDatabaseHas('users', [
            'id' => $user->id,
            'is_active' => false,
        ]);
    }

    public function test_existing_email_with_different_firebase_uid_is_rejected(): void
    {
        User::factory()->create([
            'firebase_uid' => 'firebase-existing',
            'email' => 'conflict@example.com',
        ]);
        $this->bindVerifier(new FakeFirebaseTokenVerifier(
            new FirebaseIdentity(
                uid: 'firebase-different',
                email: 'conflict@example.com',
                name: 'Conflict',
                photoUrl: null,
            ),
        ));

        $response = $this->postJson('/api/v1/auth/firebase', [
            'id_token' => 'valid-token',
        ]);

        $response
            ->assertBadRequest()
            ->assertJson([
                'success' => false,
                'message' => 'Email sudah digunakan oleh akun lain.',
            ]);

        $this->assertStringContainsString('"errors":{}', $response->getContent());

        $this->assertDatabaseCount('users', 1);
    }

    public function test_me_without_token_returns_401(): void
    {
        $this->getJson('/api/v1/me')
            ->assertUnauthorized();
    }

    public function test_me_with_valid_token_returns_current_user_and_role(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('test')->plainTextToken;

        $this->withToken($token)
            ->getJson('/api/v1/me')
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Permintaan berhasil.',
                'data' => [
                    'id' => $user->id,
                    'name' => $user->name,
                    'email' => $user->email,
                    'role' => 'pengguna',
                    'is_active' => true,
                ],
            ]);
    }

    public function test_inactive_user_is_rejected_by_me(): void
    {
        $user = User::factory()->inactive()->create();
        $token = $user->createToken('test')->plainTextToken;

        $this->withToken($token)
            ->getJson('/api/v1/me')
            ->assertForbidden();
    }

    public function test_logout_revokes_current_token_only(): void
    {
        $user = User::factory()->create();
        $currentToken = $user->createToken('current')->plainTextToken;
        $otherToken = $user->createToken('other')->plainTextToken;

        $this->withToken($currentToken)
            ->postJson('/api/v1/auth/logout')
            ->assertOk()
            ->assertExactJson([
                'success' => true,
                'message' => 'Logout berhasil.',
                'data' => null,
            ]);

        app('auth')->forgetGuards();

        $this->withToken($currentToken)
            ->getJson('/api/v1/me')
            ->assertUnauthorized();

        app('auth')->forgetGuards();

        $this->withToken($otherToken)
            ->getJson('/api/v1/me')
            ->assertOk();
    }

    private function bindVerifier(FakeFirebaseTokenVerifier $verifier): void
    {
        $this->app->bind(FirebaseTokenVerifier::class, fn () => $verifier);
    }
}

final class FakeFirebaseTokenVerifier implements FirebaseTokenVerifier
{
    public function __construct(
        private readonly FirebaseIdentity|InvalidFirebaseTokenException $result,
    ) {
    }

    public function verify(string $idToken): FirebaseIdentity
    {
        if ($this->result instanceof InvalidFirebaseTokenException) {
            throw $this->result;
        }

        return $this->result;
    }
}
