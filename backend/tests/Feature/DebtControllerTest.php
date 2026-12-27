<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class DebtControllerTest extends TestCase
{
    use RefreshDatabase;

    public function test_user_can_create_pay_partially_and_settle_debt_and_receivable(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        // 1. Catat Utang
        $createDebt = $this->postJson('/api/v1/debts', [
            'type' => 'utang',
            'person_name' => 'Budi Santoso',
            'amount' => 500000,
            'due_date' => '2026-12-31',
            'note' => 'Pinjaman bayar kos',
        ]);

        $createDebt->assertCreated()
            ->assertJsonPath('data.debt.person_name', 'Budi Santoso')
            ->assertJsonPath('data.debt.status', 'belum_lunas')
            ->assertJsonPath('data.debt.remaining_amount', 500000);

        $debtId = $createDebt->json('data.debt.id');

        // 2. Pembayaran Sebagian (Cicilan)
        $partial = $this->postJson("/api/v1/debts/{$debtId}/payments", [
            'amount' => 200000,
            'payment_date' => '2026-12-27',
            'note' => 'Cicilan pertama',
        ]);

        $partial->assertOk()
            ->assertJsonPath('data.debt.status', 'cicilan')
            ->assertJsonPath('data.debt.paid_amount', 200000)
            ->assertJsonPath('data.debt.remaining_amount', 300000);

        // 3. Tandai Lunas
        $settle = $this->postJson("/api/v1/debts/{$debtId}/settle");
        $settle->assertOk()
            ->assertJsonPath('data.debt.status', 'lunas')
            ->assertJsonPath('data.debt.remaining_amount', 0);

        // 4. Catat Piutang & Cek Ringkasan Index
        $this->postJson('/api/v1/debts', [
            'type' => 'piutang',
            'person_name' => 'Andi Wijaya',
            'amount' => 350000,
        ])->assertCreated();

        $index = $this->getJson('/api/v1/debts');
        $index->assertOk()
            ->assertJsonPath('data.summary.total_utang', 500000)
            ->assertJsonPath('data.summary.sisa_utang', 0)
            ->assertJsonPath('data.summary.total_piutang', 350000)
            ->assertJsonPath('data.summary.sisa_piutang', 350000);
    }
}
