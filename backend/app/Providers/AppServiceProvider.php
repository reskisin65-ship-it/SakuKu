<?php

namespace App\Providers;

use App\Contracts\FcmSender;
use App\Contracts\FirebaseTokenVerifier;
use App\Services\KreaitFcmSender;
use App\Services\KreaitFirebaseTokenVerifier;
use Illuminate\Support\ServiceProvider;
use InvalidArgumentException;
use Kreait\Firebase\Contract\Auth;
use Kreait\Firebase\Contract\Messaging;
use Kreait\Firebase\Factory;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        $this->app->singleton(Auth::class, function (): Auth {
            $credentials = config('firebase.credentials');
            $projectId = config('firebase.project_id');

            if (! is_string($credentials) || $credentials === ''
                || ! is_string($projectId) || $projectId === '') {
                throw new InvalidArgumentException(
                    'Konfigurasi Firebase backend belum lengkap.'
                );
            }

            return (new Factory)
                ->withServiceAccount($credentials)
                ->withProjectId($projectId)
                ->createAuth();
        });

        $this->app->singleton(Messaging::class, function (): Messaging {
            $credentials = config('firebase.credentials');
            $projectId = config('firebase.project_id');

            if (! is_string($credentials) || $credentials === ''
                || ! is_string($projectId) || $projectId === '') {
                throw new InvalidArgumentException(
                    'Konfigurasi Firebase backend belum lengkap.'
                );
            }

            return (new Factory)
                ->withServiceAccount($credentials)
                ->withProjectId($projectId)
                ->createMessaging();
        });

        $this->app->bind(
            FirebaseTokenVerifier::class,
            KreaitFirebaseTokenVerifier::class,
        );
        $this->app->bind(FcmSender::class, KreaitFcmSender::class);
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        //
    }
}
