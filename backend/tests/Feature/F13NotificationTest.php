<?php

namespace Tests\Feature;

use App\Contracts\FcmSender;
use App\Models\Budget;
use App\Models\Category;
use App\Models\DeviceToken;
use App\Models\Role;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use App\Services\BudgetThresholdNotifier;
use App\Services\FcmSendResult;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schema;
use Mockery;
use Tests\TestCase;

class F13NotificationTest extends TestCase
{
    use RefreshDatabase;

    public function test_device_tokens_are_registered_transferred_and_deleted(): void
    {
        $role = Role::factory()->pengguna()->create();
        $firstUser = User::factory()->create(['role_id' => $role->id]);
        $secondUser = User::factory()->create(['role_id' => $role->id]);

        $this->withToken($this->createToken($firstUser))
            ->postJson('/api/v1/device-tokens', [
                'token' => 'device-token',
                'platform' => 'android',
            ])
            ->assertOk();

        $this->app['auth']->forgetGuards();
        $this->withToken($this->createToken($secondUser))
            ->postJson('/api/v1/device-tokens', [
                'token' => 'device-token',
                'platform' => 'ios',
            ])
            ->assertOk();

        $this->assertDatabaseHas('device_tokens', [
            'token' => 'device-token',
            'user_id' => $secondUser->id,
            'platform' => 'ios',
        ]);

        $this->app['auth']->forgetGuards();
        $this->withToken($this->createToken($secondUser))
            ->deleteJson('/api/v1/device-tokens', [
                'token' => 'device-token',
            ])
            ->assertOk();

        $this->assertDatabaseMissing('device_tokens', [
            'token' => 'device-token',
        ]);

        $this->app['auth']->forgetGuards();
        $this->flushHeaders();
        $this->postJson('/api/v1/device-tokens', [
            'token' => 'device-token',
            'platform' => 'android',
        ])
            ->assertUnauthorized();
    }

    public function test_budget_80_and_100_thresholds_are_sent_once(): void
    {
        $sender = Mockery::mock(FcmSender::class);
        $sender->shouldReceive('send')
            ->twice()
            ->andReturn(
                new FcmSendResult(1),
                new FcmSendResult(1),
            );
        $this->app->instance(FcmSender::class, $sender);

        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);
        $budget = Budget::factory()->create([
            'user_id' => $user->id,
            'category_id' => $category->id,
            'month' => 12,
            'year' => 2026,
            'amount_limit' => 1000,
        ]);
        DeviceToken::factory()->create([
            'user_id' => $user->id,
            'token' => 'device-token',
        ]);

        $this->createTransaction($user, $wallet, $category, 800);
        app(BudgetThresholdNotifier::class)->check($budget);
        app(BudgetThresholdNotifier::class)->check($budget);

        $this->createTransaction($user, $wallet, $category, 200);
        app(BudgetThresholdNotifier::class)->check($budget);
        app(BudgetThresholdNotifier::class)->check($budget);

        $this->assertDatabaseCount('notification_logs', 2);
    }

    public function test_below_threshold_does_not_send(): void
    {
        $sender = Mockery::mock(FcmSender::class);
        $sender->shouldNotReceive('send');
        $this->app->instance(FcmSender::class, $sender);

        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);
        $budget = Budget::factory()->create([
            'user_id' => $user->id,
            'category_id' => $category->id,
            'month' => 12,
            'year' => 2026,
            'amount_limit' => 1000,
        ]);
        DeviceToken::factory()->create([
            'user_id' => $user->id,
            'token' => 'device-token',
        ]);

        $this->createTransaction($user, $wallet, $category, 799);
        app(BudgetThresholdNotifier::class)->check($budget);

        $this->assertDatabaseCount('notification_logs', 0);
    }

    public function test_daily_reminder_is_not_duplicated_on_the_same_date(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-12-21 20:00:00', 'Asia/Jakarta'));

        $sender = Mockery::mock(FcmSender::class);
        $sender->shouldReceive('send')
            ->once()
            ->andReturn(new FcmSendResult(1));
        $this->app->instance(FcmSender::class, $sender);

        $user = User::factory()->create(['is_active' => true]);
        DeviceToken::factory()->create([
            'user_id' => $user->id,
            'token' => 'device-token',
        ]);

        try {
            Artisan::call('notifications:daily-reminder');
            Artisan::call('notifications:daily-reminder');
        } finally {
            Carbon::setTestNow();
        }

        $this->assertDatabaseCount('notification_logs', 1);
    }

    public function test_daily_reminder_is_sent_at_the_users_selected_time(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-12-21 08:15:00', 'Asia/Jakarta'));

        $sender = Mockery::mock(FcmSender::class);
        $sender->shouldReceive('send')
            ->once()
            ->with(
                ['selected-time-token'],
                'Pengingat pencatatan harian',
                'Sudah mencatat pengeluaran dan pemasukan hari ini?',
                [
                    'type' => 'daily_reminder',
                    'route' => 'transactions',
                ],
            )
            ->andReturn(new FcmSendResult(1));
        $this->app->instance(FcmSender::class, $sender);

        $role = Role::factory()->pengguna()->create();
        $user = User::factory()->create([
            'role_id' => $role->id,
            'daily_reminder_time' => '08:15',
        ]);
        $otherUser = User::factory()->create([
            'role_id' => $role->id,
            'daily_reminder_time' => '09:00',
        ]);
        DeviceToken::factory()->create([
            'user_id' => $user->id,
            'token' => 'selected-time-token',
        ]);
        DeviceToken::factory()->create([
            'user_id' => $otherUser->id,
            'token' => 'other-user-token',
        ]);

        try {
            Artisan::call('notifications:daily-reminder');
        } finally {
            Carbon::setTestNow();
        }

        $this->assertDatabaseHas('notification_logs', [
            'user_id' => $user->id,
            'type' => 'daily_reminder',
            'notification_date' => '2026-12-21 00:00:00',
        ]);
        $this->assertDatabaseMissing('notification_logs', [
            'user_id' => $otherUser->id,
            'type' => 'daily_reminder',
        ]);
        $this->assertDatabaseHas('users', [
            'id' => $otherUser->id,
            'daily_reminder_time' => '09:00',
        ]);
    }

    public function test_daily_reminder_is_not_sent_before_the_users_selected_time(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-12-21 08:14:00', 'Asia/Jakarta'));

        $sender = Mockery::mock(FcmSender::class);
        $sender->shouldNotReceive('send');
        $this->app->instance(FcmSender::class, $sender);

        $user = User::factory()->create(['daily_reminder_time' => '08:15']);
        DeviceToken::factory()->create(['user_id' => $user->id]);

        try {
            Artisan::call('notifications:daily-reminder');
        } finally {
            Carbon::setTestNow();
        }

        $this->assertDatabaseCount('notification_logs', 0);
    }

    public function test_daily_reminder_is_not_sent_when_the_user_disabled_it(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-12-21 08:15:00', 'Asia/Jakarta'));

        $sender = Mockery::mock(FcmSender::class);
        $sender->shouldNotReceive('send');
        $this->app->instance(FcmSender::class, $sender);

        $user = User::factory()->create(['daily_reminder_time' => null]);
        DeviceToken::factory()->create(['user_id' => $user->id]);

        try {
            Artisan::call('notifications:daily-reminder');
        } finally {
            Carbon::setTestNow();
        }

        $this->assertDatabaseCount('notification_logs', 0);
    }

    public function test_users_without_a_saved_reminder_time_default_to_eight_pm(): void
    {
        $user = User::factory()->create();

        $this->assertSame('20:00', substr((string) $user->daily_reminder_time, 0, 5));
        $reminderColumn = collect(Schema::getColumns('users'))
            ->firstWhere('name', 'daily_reminder_time');
        $this->assertStringContainsString('20:00', (string) $reminderColumn['default']);
    }

    public function test_reminder_preference_updates_only_the_authenticated_user(): void
    {
        $role = Role::factory()->pengguna()->create();
        $user = User::factory()->create(['role_id' => $role->id]);
        $otherUser = User::factory()->create([
            'role_id' => $role->id,
            'daily_reminder_time' => '21:00',
        ]);

        $this->withToken($this->createToken($user))
            ->putJson('/api/v1/me/daily-reminder', [
                'daily_reminder_time' => '07:30',
            ])
            ->assertOk()
            ->assertJsonPath('data.daily_reminder_time', '07:30');

        $this->assertDatabaseHas('users', [
            'id' => $user->id,
            'daily_reminder_time' => '07:30',
        ]);
        $this->assertDatabaseHas('users', [
            'id' => $otherUser->id,
            'daily_reminder_time' => '21:00',
        ]);

        $this->app['auth']->forgetGuards();
        $this->withToken($this->createToken($user))
            ->putJson('/api/v1/me/daily-reminder', [
                'daily_reminder_time' => null,
            ])
            ->assertOk()
            ->assertJsonPath('data.daily_reminder_time', null);
    }

    public function test_daily_reminder_api_rejects_invalid_times(): void
    {
        $user = User::factory()->create();

        $this->withToken($this->createToken($user))
            ->putJson('/api/v1/me/daily-reminder', [
                'daily_reminder_time' => '25:70',
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('daily_reminder_time');
    }

    public function test_unknown_fcm_token_is_deleted(): void
    {
        $sender = Mockery::mock(FcmSender::class);
        $sender->shouldReceive('send')
            ->once()
            ->andReturn(new FcmSendResult(0, ['device-token']));
        $this->app->instance(FcmSender::class, $sender);

        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);
        $budget = Budget::factory()->create([
            'user_id' => $user->id,
            'category_id' => $category->id,
            'month' => 12,
            'year' => 2026,
            'amount_limit' => 1000,
        ]);
        DeviceToken::factory()->create([
            'user_id' => $user->id,
            'token' => 'device-token',
        ]);

        $this->createTransaction($user, $wallet, $category, 800);
        app(BudgetThresholdNotifier::class)->check($budget);

        $this->assertDatabaseMissing('device_tokens', ['token' => 'device-token']);
        $this->assertDatabaseCount('notification_logs', 0);
    }

    private function createTransaction(
        User $user,
        Wallet $wallet,
        Category $category,
        float $amount,
    ): void {
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => $category->id,
            'type' => 'pengeluaran',
            'amount' => $amount,
            'transaction_date' => '2026-12-15',
        ]);
    }

    private function createToken(User $user): string
    {
        return $user->createToken('f13-test')->plainTextToken;
    }
}
