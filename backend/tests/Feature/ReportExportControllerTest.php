<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ReportExportControllerTest extends TestCase
{
    use RefreshDatabase;

    public function test_monthly_csv_contains_summary_and_transactions(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id, 'name' => 'Tunai']);
        $food = Category::factory()->create([
            'user_id' => null, 'name' => 'Makan dan Minum', 'type' => 'pengeluaran', 'is_default' => true,
        ]);
        $salary = Category::factory()->create([
            'user_id' => null, 'name' => 'Gaji', 'type' => 'pendapatan', 'is_default' => true,
        ]);

        $this->makeTransaction($user, $wallet, $salary, 'pendapatan', 5000000, '2026-12-01');
        $this->makeTransaction($user, $wallet, $food, 'pengeluaran', 75000, '2026-12-05');
        $this->makeTransaction($user, $wallet, $food, 'transfer_keluar', 200000, '2026-12-06');
        // Di luar periode, tidak boleh ikut.
        $this->makeTransaction($user, $wallet, $food, 'pengeluaran', 999000, '2026-11-30');

        $response = $this->withToken($this->createToken($user))
            ->get('/api/v1/reports/export?format=csv&period=monthly&year=2026&month=12')
            ->assertOk()
            ->assertHeader('Content-Type', 'text/csv; charset=UTF-8');

        $csv = $response->getContent();
        $this->assertStringContainsString('Desember 2026', $csv);
        $this->assertStringContainsString('"Total Pendapatan","5000000"', $csv);
        $this->assertStringContainsString('"Total Pengeluaran","75000"', $csv);
        $this->assertStringContainsString('"Selisih","4925000"', $csv);
        $this->assertStringContainsString('"Tanggal","Tipe","Kategori","Dompet","Jumlah","Catatan"', $csv);
        $this->assertStringContainsString('Makan dan Minum', $csv);
        $this->assertStringContainsString('Transfer Keluar', $csv);
        $this->assertStringNotContainsString('999000', $csv);
        $this->assertStringContainsString(
            'sakuku-laporan-2026-12.csv',
            $response->headers->get('Content-Disposition'),
        );
    }

    public function test_yearly_pdf_is_a_pdf_and_excludes_other_users(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->create([
            'user_id' => null, 'name' => 'Gaji', 'type' => 'pendapatan', 'is_default' => true,
        ]);
        $this->makeTransaction($user, $wallet, $category, 'pendapatan', 1000000, '2026-03-10');

        $other = User::factory()->create(['role_id' => $user->role_id]);
        $otherWallet = Wallet::factory()->create(['user_id' => $other->id]);
        $this->makeTransaction($other, $otherWallet, $category, 'pendapatan', 777000, '2026-03-11');

        $response = $this->withToken($this->createToken($user))
            ->get('/api/v1/reports/export?format=pdf&period=yearly&year=2026')
            ->assertOk()
            ->assertHeader('Content-Type', 'application/pdf');

        $pdf = $response->getContent();
        $this->assertStringStartsWith('%PDF', $pdf);
        $this->assertStringContainsString('Tahun 2026', $pdf);
        $this->assertStringContainsString('Rp1.000.000', $pdf);
        $this->assertStringNotContainsString('777.000', $pdf);
        $this->assertStringContainsString(
            'sakuku-laporan-2026.pdf',
            $response->headers->get('Content-Disposition'),
        );
    }

    public function test_export_validates_parameters_and_requires_login(): void
    {
        $user = User::factory()->create();

        $this->getJson('/api/v1/reports/export?format=csv&period=monthly&year=2026&month=12')
            ->assertUnauthorized();

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/reports/export?format=xlsx&period=monthly&year=2026&month=12')
            ->assertUnprocessable()
            ->assertJsonValidationErrors('format');

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/reports/export?format=csv&period=monthly&year=2026')
            ->assertUnprocessable()
            ->assertJsonValidationErrors('month');
    }

    private function makeTransaction(
        User $user,
        Wallet $wallet,
        Category $category,
        string $type,
        float $amount,
        string $date,
    ): void {
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => $category->id,
            'type' => $type,
            'amount' => $amount,
            'transaction_date' => $date,
        ]);
    }

    private function createToken(User $user): string
    {
        return $user->createToken('report-test')->plainTextToken;
    }
}
