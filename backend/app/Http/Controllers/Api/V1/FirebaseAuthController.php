<?php

namespace App\Http\Controllers\Api\V1;

use App\Contracts\FirebaseTokenVerifier;
use App\Exceptions\InvalidFirebaseTokenException;
use App\Http\Controllers\Controller;
use App\Http\Requests\FirebaseLoginRequest;
use App\Http\Requests\UpdateDailyReminderRequest;
use App\Http\Resources\UserResource;
use App\Http\Responses\ApiResponse;
use App\Models\Role;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

final class FirebaseAuthController extends Controller
{
    public function login(
        FirebaseLoginRequest $request,
        FirebaseTokenVerifier $verifier,
    ): JsonResponse {
        try {
            $identity = $verifier->verify($request->validated('id_token'));
        } catch (InvalidFirebaseTokenException) {
            return ApiResponse::error(
                'Firebase ID Token tidak valid.',
                [],
                401,
            );
        }

        $result = DB::transaction(function () use ($identity): array {
            $user = User::query()
                ->where('firebase_uid', $identity->uid)
                ->first();

            $emailOwner = User::query()
                ->where('email', $identity->email)
                ->first();

            if ($emailOwner !== null && ($user === null || $emailOwner->id !== $user->id)) {
                return ['status' => 'email_conflict'];
            }

            if ($user !== null && ! $user->is_active) {
                return ['status' => 'inactive'];
            }

            if ($user === null) {
                $roleName = strcasecmp(
                    $identity->email,
                    (string) config('firebase.admin_email'),
                ) === 0 ? 'admin' : 'pengguna';

                $role = Role::query()->where('name', $roleName)->firstOrFail();
                $user = User::query()->create([
                    'role_id' => $role->id,
                    'firebase_uid' => $identity->uid,
                    'name' => $identity->name ?? Str::before($identity->email, '@'),
                    'email' => $identity->email,
                    'photo_url' => $identity->photoUrl,
                    'currency' => 'IDR',
                    'is_active' => true,
                    'last_login_at' => now(),
                ]);
            } else {
                $user->forceFill([
                    'email' => $identity->email,
                    'last_login_at' => now(),
                ]);
                $user->save();
            }

            $user->load('role');

            return [
                'status' => 'ok',
                'user' => $user,
            ];
        });

        if ($result['status'] === 'email_conflict') {
            return ApiResponse::error(
                'Email sudah digunakan oleh akun lain.',
                [],
                400,
            );
        }

        if ($result['status'] === 'inactive') {
            return ApiResponse::error(
                'Akun pengguna tidak aktif.',
                [],
                403,
            );
        }

        $user = $result['user'];
        $token = $user->createToken('api-session')->plainTextToken;

        return ApiResponse::success([
            'access_token' => $token,
            'token_type' => 'Bearer',
            'user' => UserResource::make($user)->resolve(),
        ], 'Login berhasil.');
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user()->load('role');

        return ApiResponse::success(
            UserResource::make($user)->resolve(),
        );
    }

            // Unggah foto profil
    public function updatePhoto(Request $request): JsonResponse
    {
        $request->validate(['photo' => ['required', 'image', 'max:2048']]);
        $file = $request->file('photo');
        $name = Str::uuid().'.'.$file->extension();
        $file->move(public_path('avatars'), $name);
        $request->user()->forceFill(['photo_url' => 'avatars/'.$name])->save();

        return $this->me($request);
    }
    // Ubah nama profil
    public function updateProfile(Request $request): JsonResponse
    {
                $data = $request->validate([
            'name' => ['required', 'string', 'max:100'],
            'currency' => ['sometimes', 'in:IDR,USD,SGD,MYR'],
        ]);
        $request->user()->forceFill($data)->save();

        return $this->me($request);
    }

    public function updateDailyReminder(
        UpdateDailyReminderRequest $request,
    ): JsonResponse {
        $request->user()->update($request->validated());

        return $this->me($request);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return ApiResponse::success(
            null,
            'Logout berhasil.',
        );
    }
}
