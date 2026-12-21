<?php

use App\Http\Controllers\Api\V1\HealthController;
use App\Http\Controllers\Api\V1\FirebaseAuthController;
use Illuminate\Support\Facades\Route;

Route::get('/health', HealthController::class);

Route::post('/auth/firebase', [FirebaseAuthController::class, 'login'])
    ->middleware('throttle:10,1');

Route::middleware(['auth:sanctum', 'active.user'])->group(function () {
    Route::get('/me', [FirebaseAuthController::class, 'me']);
    Route::post('/auth/logout', [FirebaseAuthController::class, 'logout']);
});
