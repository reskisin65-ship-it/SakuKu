<?php

use App\Http\Middleware\EnsureUserIsActive;
use App\Http\Middleware\EnsureUserIsAdmin;
use App\Http\Responses\ApiResponse;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Exceptions\ThrottleRequestsException;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
        apiPrefix: 'api/v1',
    )
    ->withCommands()
    ->withSchedule(function (Schedule $schedule): void {
        $schedule->command('notifications:daily-reminder')
            ->dailyAt('20:00')
            ->timezone('Asia/Jakarta');
    })
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias([
            'active.user' => EnsureUserIsActive::class,
            'admin' => EnsureUserIsAdmin::class,
        ]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );

        $exceptions->render(function (Throwable $exception, Request $request) {
            if (! $request->is('api/*')) {
                return null;
            }

            if ($exception instanceof ValidationException) {
                return ApiResponse::error(
                    'Data permintaan tidak valid.',
                    $exception->errors(),
                    422,
                );
            }

            if ($exception instanceof AuthenticationException) {
                return ApiResponse::error(
                    'Autentikasi diperlukan.',
                    [],
                    401,
                );
            }

            if ($exception instanceof ThrottleRequestsException) {
                return ApiResponse::error(
                    'Terlalu banyak permintaan.',
                    [],
                    429,
                );
            }

            if ($exception instanceof NotFoundHttpException) {
                return ApiResponse::error(
                    'Route API tidak ditemukan.',
                    [],
                    404,
                );
            }

            return ApiResponse::error(
                'Terjadi kesalahan pada server.',
                [],
                500,
            );
        });
    })->create();
