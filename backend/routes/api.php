<?php

use App\Http\Controllers\Api\V1\AdminCategoryController;
use App\Http\Controllers\Api\V1\AdminUserController;
use App\Http\Controllers\Api\V1\AnalyticsController;
use App\Http\Controllers\Api\V1\BudgetController;
use App\Http\Controllers\Api\V1\CategoryController;
use App\Http\Controllers\Api\V1\DebtController;
use App\Http\Controllers\Api\V1\DeviceTokenController;
use App\Http\Controllers\Api\V1\FirebaseAuthController;
use App\Http\Controllers\Api\V1\HealthController;
use App\Http\Controllers\Api\V1\HomeController;
use App\Http\Controllers\Api\V1\InsightsController;
use App\Http\Controllers\Api\V1\ReportExportController;
use App\Http\Controllers\Api\V1\TransactionController;
use App\Http\Controllers\Api\V1\TransactionSyncController;
use App\Http\Controllers\Api\V1\TransactionTemplateController;
// danies
use App\Http\Controllers\Api\V1\WalletController;
use Illuminate\Support\Facades\Route;

Route::get('/health', HealthController::class);

Route::post('/auth/firebase', [FirebaseAuthController::class, 'login'])
    ->middleware('throttle:10,1');

Route::middleware(['auth:sanctum', 'active.user'])->group(function () {
    Route::get('/me', [FirebaseAuthController::class, 'me']);
    Route::put('/me', [FirebaseAuthController::class, 'updateProfile']);
    Route::put('/me/daily-reminder', [FirebaseAuthController::class, 'updateDailyReminder']);
    Route::post('/me/photo', [FirebaseAuthController::class, 'updatePhoto']);
    Route::post('/auth/logout', [FirebaseAuthController::class, 'logout']);

    Route::post('/device-tokens', [DeviceTokenController::class, 'store']);
    Route::delete('/device-tokens', [DeviceTokenController::class, 'destroy']);

    Route::get('/wallets', [WalletController::class, 'index']);
    Route::post('/wallets', [WalletController::class, 'store']);
    Route::get('/wallets/{id}', [WalletController::class, 'show']);
    Route::put('/wallets/{id}', [WalletController::class, 'update']);
    Route::delete('/wallets/{id}', [WalletController::class, 'destroy']);
    Route::post('/wallets/{id}/archive', [WalletController::class, 'archive']);
    Route::post('/wallets/{id}/unarchive', [WalletController::class, 'unarchive']);
    Route::post('/wallets/transfer', [WalletController::class, 'transfer']);

    Route::get('/budgets', [BudgetController::class, 'index']);
    Route::post('/budgets', [BudgetController::class, 'store']);
    Route::put('/budgets/{id}', [BudgetController::class, 'update']);
    Route::delete('/budgets/{id}', [BudgetController::class, 'destroy']);

    Route::get('/templates', [TransactionTemplateController::class, 'index']);
    Route::post('/templates', [TransactionTemplateController::class, 'store']);
    Route::delete('/templates/{id}', [TransactionTemplateController::class, 'destroy']);
    Route::get('/categories', [CategoryController::class, 'index']);
    Route::post('/categories', [CategoryController::class, 'store']);
    Route::put('/categories/{id}', [CategoryController::class, 'update']);
    Route::delete('/categories/{id}', [CategoryController::class, 'destroy']);

    // Kategori bawaan hanya dikelola Admin
    Route::middleware('admin')->group(function () {
        Route::get('/admin/categories', [AdminCategoryController::class, 'index']);
        Route::post('/admin/categories', [AdminCategoryController::class, 'store']);
        Route::put('/admin/categories/{id}', [AdminCategoryController::class, 'update']);
        Route::delete('/admin/categories/{id}', [AdminCategoryController::class, 'destroy']);
        Route::get('/admin/users', [AdminUserController::class, 'index']);
        Route::put('/admin/users/{id}', [AdminUserController::class, 'update']);
        Route::get('/admin/statistics', [AdminUserController::class, 'statistics']);
    });

    Route::get('/home', [HomeController::class, 'show']);
    Route::get('/reports/export', [ReportExportController::class, 'export']);
    Route::get('/insights', [InsightsController::class, 'index']);

    Route::post('/transactions/sync', [TransactionSyncController::class, 'store']);

    // danies
    Route::get('/transactions', [TransactionController::class, 'index']);
    Route::post('/transactions', [TransactionController::class, 'store']);
    Route::get('/transactions/{id}', [TransactionController::class, 'show']);
    Route::match(['put', 'post'], '/transactions/{id}', [TransactionController::class, 'update']);
    Route::delete('/transactions/{id}', [TransactionController::class, 'destroy']);

    // === FITUR DENIS: F10 & F11 (Dashboard Bulanan & Tahunan) ===
    Route::get('/analytics/monthly', [AnalyticsController::class, 'monthly']);
    Route::get('/analytics/yearly', [AnalyticsController::class, 'yearly']);

    // === FITUR DENIS: A03 (Catatan Utang & Piutang) ===
    // A02 Target Tabungan
    Route::controller(\App\Http\Controllers\Api\V1\SavingsGoalController::class)->group(function () {
        Route::get('/savings-goals', 'index');
        Route::post('/savings-goals', 'store');
        Route::post('/savings-goals/{id}/deposit', 'deposit');
        Route::post('/savings-goals/{id}/remove', 'destroy');
    });

    // A07 Tag Transaksi
    Route::get('/tags', [\App\Http\Controllers\Api\V1\TagController::class, 'index']);
    Route::get('/transactions/{id}/tags', [\App\Http\Controllers\Api\V1\TagController::class, 'show']);
    Route::post('/transactions/{id}/tags', [\App\Http\Controllers\Api\V1\TagController::class, 'update']);

    Route::get('/debts', [DebtController::class, 'index']);
    Route::post('/debts', [DebtController::class, 'store']);
    Route::put('/debts/{id}', [DebtController::class, 'update']);
    Route::delete('/debts/{id}', [DebtController::class, 'destroy']);
    Route::post('/debts/{id}/payments', [DebtController::class, 'storePayment']);
    Route::post('/debts/{id}/settle', [DebtController::class, 'settle']);
});
