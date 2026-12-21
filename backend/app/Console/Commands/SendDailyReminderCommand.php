<?php

namespace App\Console\Commands;

use App\Models\User;
use App\Services\FcmNotificationDispatcher;
use Illuminate\Console\Command;

final class SendDailyReminderCommand extends Command
{
    protected $signature = 'notifications:daily-reminder';

    protected $description = 'Kirim pengingat pencatatan harian kepada pengguna aktif.';

    public function handle(FcmNotificationDispatcher $dispatcher): int
    {
        $date = now('Asia/Jakarta')->toDateString();

        User::query()
            ->where('is_active', true)
            ->whereHas('deviceTokens')
            ->chunkById(100, function ($users) use ($dispatcher, $date): void {
                foreach ($users as $user) {
                    $dispatcher->send(
                        $user,
                        "daily-reminder:{$user->id}:{$date}",
                        [
                            'user_id' => $user->id,
                            'type' => 'daily_reminder',
                            'notification_date' => $date,
                        ],
                        'Pengingat pencatatan harian',
                        'Sudah mencatat pengeluaran dan pemasukan hari ini?',
                        [
                            'type' => 'daily_reminder',
                            'route' => 'transactions',
                        ],
                    );
                }
            });

        return self::SUCCESS;
    }
}
