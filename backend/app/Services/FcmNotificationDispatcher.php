<?php

namespace App\Services;

use App\Contracts\FcmSender;
use App\Models\DeviceToken;
use App\Models\NotificationLog;
use App\Models\User;
use Illuminate\Support\Facades\Log;
use Throwable;

final readonly class FcmNotificationDispatcher
{
    public function __construct(private FcmSender $sender) {}

    /**
     * @param  array<string, mixed>  $logAttributes
     * @param  array<string, string>  $data
     */
    public function send(
        User $user,
        string $logKey,
        array $logAttributes,
        string $title,
        string $body,
        array $data,
    ): bool {
        $tokens = DeviceToken::query()
            ->where('user_id', $user->id)
            ->pluck('token')
            ->all();

        if ($tokens === []) {
            return false;
        }

        $log = NotificationLog::query()->firstOrCreate(
            ['log_key' => $logKey],
            [...$logAttributes, 'log_key' => $logKey],
        );

        if (! $log->wasRecentlyCreated) {
            return false;
        }

        try {
            $result = $this->sender->send($tokens, $title, $body, $data);
        } catch (Throwable $exception) {
            $log->delete();
            Log::warning('Pengiriman FCM gagal.', [
                'exception' => $exception::class,
            ]);

            return false;
        }

        if ($result->unknownTokens !== []) {
            DeviceToken::query()
                ->where('user_id', $user->id)
                ->whereIn('token', $result->unknownTokens)
                ->delete();
        }

        if ($result->sentCount === 0) {
            $log->delete();

            return false;
        }

        return true;
    }
}
