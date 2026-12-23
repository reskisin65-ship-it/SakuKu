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
        $now = now('Asia/Jakarta');
        $date = $now->toDateString();
        $time = $now->format('H:i');

        User::query()
            ->where('is_active', true)
            ->whereNotNull('daily_reminder_time')
            ->whereHas('deviceTokens')
            ->chunkById(100, function ($users) use ($dispatcher, $date, $time): void {
                foreach ($users as $user) {
                    if (substr((string) $user->daily_reminder_time, 0, 5) !== $time) {
                        continue;
                    }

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
