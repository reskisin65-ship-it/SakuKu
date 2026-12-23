<?php

namespace Tests\Feature;

use App\Models\Budget;
use App\Models\Category;
use App\Models\Role;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\TestCase;

class InsightsControllerTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow(Carbon::parse('2026-12-23 12:00:00', 'Asia/Jakarta'));
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    public function test_largest_category_includes_its_share_of_expenses(): void
    {
        [$user, $wallet] = $this->makeUserAndWallet();
        $food = $this->makeExpenseCategory('Makan');
        $travel = $this->makeExpenseCategory('Transportasi');
        $this->addExpense($user, $wallet, $food, 100, '2026-12-02');
        $this->addExpense($user, $wallet, $food, 50, '2026-12-03');
        $this->addExpense($user, $wallet, $travel, 50, '2026-12-04');

        $data = $this->requestInsights($user)->assertOk()->json('data');

        $this->assertSame('Makan', $data['insights']['largest_category']['category_name']);
        $this->assertEquals(150, $data['insights']['largest_category']['amount']);
        $this->assertEquals(75, $data['insights']['largest_category']['percentage']);
    }

    public function test_comparison_reports_an_increase(): void
    {
        [$user, $wallet, $category] = $this->makeExpenseData();
        $this->addExpense($user, $wallet, $category, 400, '2026-11-10');
        $this->addExpense($user, $wallet, $category, 600, '2026-12-10');

        $comparison = $this->requestInsights($user)
            ->assertOk()
            ->json('data.insights.month_comparison');

        $this->assertSame('up', $comparison['trend']);
        $this->assertEquals(200, $comparison['difference']);
        $this->assertEquals(50, $comparison['percentage_change']);
    }

    public function test_comparison_reports_a_decrease(): void
    {
        [$user, $wallet, $category] = $this->makeExpenseData();
        $this->addExpense($user, $wallet, $category, 600, '2026-11-10');
        $this->addExpense($user, $wallet, $category, 400, '2026-12-10');

        $comparison = $this->requestInsights($user)
            ->assertOk()
            ->json('data.insights.month_comparison');

        $this->assertSame('down', $comparison['trend']);
        $this->assertEquals(-200, $comparison['difference']);
        $this->assertEquals(-33.33, $comparison['percentage_change']);
    }

    public function test_zero_previous_expenses_has_no_fake_percentage(): void
    {
        [$user, $wallet, $category] = $this->makeExpenseData();
        $this->addExpense($user, $wallet, $category, 400, '2026-12-10');

        $comparison = $this->requestInsights($user)
            ->assertOk()
            ->json('data.insights.month_comparison');

        $this->assertFalse($comparison['available']);
        $this->assertSame('no_comparison', $comparison['reason']);
        $this->assertNull($comparison['previous_amount']);
        $this->assertNull($comparison['percentage_change']);
    }

    public function test_daily_average_uses_elapsed_days_for_current_month(): void
    {
        [$user, $wallet, $category] = $this->makeExpenseData();
        $this->addExpense($user, $wallet, $category, 1000, '2026-12-10');

        $average = $this->requestInsights($user)
            ->assertOk()
            ->json('data.insights.daily_average');

        $this->assertSame(23, $average['elapsed_days']);
        $this->assertEquals(43.48, $average['amount']);
    }

    public function test_daily_average_uses_full_days_for_a_past_month(): void
    {
        [$user, $wallet, $category] = $this->makeExpenseData();
        $this->addExpense($user, $wallet, $category, 900, '2026-11-10');

        $average = $this->requestInsights($user, 11)
            ->assertOk()
            ->json('data.insights.daily_average');

        $this->assertSame(30, $average['elapsed_days']);
        $this->assertEquals(30, $average['amount']);
    }

    public function test_month_end_forecast_projects_daily_average_to_all_month_days(): void
    {
        [$user, $wallet, $category] = $this->makeExpenseData();
        $this->addExpense($user, $wallet, $category, 1000, '2026-12-10');

        $forecast = $this->requestInsights($user)
            ->assertOk()
            ->json('data.insights.month_end_forecast');

        $this->assertSame(31, $forecast['days_in_month']);
        $this->assertEquals(1347.83, $forecast['amount']);
    }

    public function test_safe_daily_spending_uses_budgeted_expenses_and_includes_today(): void
    {
        [$user, $wallet] = $this->makeUserAndWallet();
        $budgeted = $this->makeExpenseCategory('Makan');
        $notBudgeted = $this->makeExpenseCategory('Transportasi');
        Budget::factory()->create([
            'user_id' => $user->id,
            'category_id' => $budgeted->id,
            'month' => 12,
            'year' => 2026,
            'amount_limit' => 10000,
        ]);
        $this->addExpense($user, $wallet, $budgeted, 2000, '2026-12-10');
        $this->addExpense($user, $wallet, $notBudgeted, 500, '2026-12-11');

        $safeDaily = $this->requestInsights($user)
            ->assertOk()
            ->json('data.insights.safe_daily_spending');

        $this->assertSame(9, $safeDaily['days_remaining']);
        $this->assertEquals(8000, $safeDaily['remaining_budget']);
        $this->assertEquals(888.89, $safeDaily['amount']);
    }

    public function test_safe_daily_spending_marks_missing_budget(): void
    {
        [$user, $wallet, $category] = $this->makeExpenseData();
        $this->addExpense($user, $wallet, $category, 500, '2026-12-10');

        $safeDaily = $this->requestInsights($user)
            ->assertOk()
            ->json('data.insights.safe_daily_spending');

        $this->assertFalse($safeDaily['available']);
        $this->assertSame('no_budget', $safeDaily['reason']);
        $this->assertNull($safeDaily['amount']);
    }

    public function test_safe_daily_spending_never_returns_negative_after_budget_exceeded(): void
    {
        [$user, $wallet, $category] = $this->makeExpenseData();
        Budget::factory()->create([
            'user_id' => $user->id,
            'category_id' => $category->id,
            'month' => 12,
            'year' => 2026,
            'amount_limit' => 100,
        ]);
        $this->addExpense($user, $wallet, $category, 150, '2026-12-10');

        $safeDaily = $this->requestInsights($user)
            ->assertOk()
            ->json('data.insights.safe_daily_spending');

        $this->assertSame('budget_exceeded', $safeDaily['reason']);
        $this->assertEquals(0, $safeDaily['remaining_budget']);
        $this->assertEquals(0, $safeDaily['amount']);
    }

    public function test_highest_expense_day_returns_its_date_and_total(): void
    {
        [$user, $wallet, $category] = $this->makeExpenseData();
        $this->addExpense($user, $wallet, $category, 100, '2026-12-12');
        $this->addExpense($user, $wallet, $category, 80, '2026-12-05');
        $this->addExpense($user, $wallet, $category, 50, '2026-12-05');

        $highestDay = $this->requestInsights($user)
            ->assertOk()
            ->json('data.insights.highest_expense_day');

        $this->assertSame('2026-12-05', $highestDay['date']);
        $this->assertEquals(130, $highestDay['amount']);
    }

    public function test_tied_highest_expense_days_choose_the_earliest_date(): void
    {
        [$user, $wallet, $category] = $this->makeExpenseData();
        $this->addExpense($user, $wallet, $category, 100, '2026-12-12');
        $this->addExpense($user, $wallet, $category, 100, '2026-12-05');

        $highestDay = $this->requestInsights($user)
            ->assertOk()
            ->json('data.insights.highest_expense_day');

        $this->assertSame('2026-12-05', $highestDay['date']);
    }

    public function test_no_expenses_returns_an_explicit_empty_state(): void
    {
        [$user] = $this->makeUserAndWallet();

        $data = $this->requestInsights($user)->assertOk()->json('data');

        $this->assertFalse($data['has_expenses']);
        $this->assertFalse($data['insights']['largest_category']['available']);
        $this->assertSame(
            'no_expenses',
            $data['insights']['largest_category']['reason'],
        );
        $this->assertFalse($data['insights']['highest_expense_day']['available']);
    }

    public function test_transfers_are_not_counted_as_expenses(): void
    {
        [$user, $wallet, $category] = $this->makeExpenseData();
        $this->addExpense($user, $wallet, $category, 100, '2026-12-10');
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => null,
            'type' => 'transfer_masuk',
            'amount' => 9000,
            'transaction_date' => '2026-12-11',
        ]);
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => null,
            'type' => 'transfer_keluar',
            'amount' => 7000,
            'transaction_date' => '2026-12-12',
        ]);

        $data = $this->requestInsights($user)->assertOk()->json('data');

        $this->assertEquals(100, $data['insights']['largest_category']['amount']);
        $this->assertEquals(4.35, $data['insights']['daily_average']['amount']);
    }

    public function test_other_users_expenses_do_not_affect_insights(): void
    {
        [$user, $wallet, $category] = $this->makeExpenseData();
        $this->addExpense($user, $wallet, $category, 100, '2026-12-10');

        $role = Role::query()->where('id', $user->role_id)->firstOrFail();
        $otherUser = User::factory()->create(['role_id' => $role->id]);
        $otherWallet = Wallet::factory()->create(['user_id' => $otherUser->id]);
        $this->addExpense($otherUser, $otherWallet, $category, 9000, '2026-12-10');

        $data = $this->requestInsights($user)->assertOk()->json('data');

        $this->assertEquals(100, $data['insights']['largest_category']['amount']);
        $this->assertEquals(4.35, $data['insights']['daily_average']['amount']);
    }

    public function test_authentication_and_period_validation_are_enforced(): void
    {
        $this->getJson('/api/v1/insights?month=12&year=2026')->assertUnauthorized();

        $user = User::factory()->create();
        $token = $this->createToken($user);

        $this->withToken($token)
            ->getJson('/api/v1/insights?month=13&year=2026')
            ->assertUnprocessable();
        $this->withToken($token)
            ->getJson('/api/v1/insights?month=12&year=1999')
            ->assertUnprocessable();
    }

    private function makeExpenseData(): array
    {
        [$user, $wallet] = $this->makeUserAndWallet();

        return [$user, $wallet, $this->makeExpenseCategory('Makan')];
    }

    private function makeUserAndWallet(): array
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);

        return [$user, $wallet];
    }

    private function makeExpenseCategory(string $name): Category
    {
        return Category::factory()->default()->create([
            'name' => $name,
            'type' => 'pengeluaran',
        ]);
    }

    private function addExpense(
        User $user,
        Wallet $wallet,
        Category $category,
        float $amount,
        string $date,
    ): void {
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => $category->id,
            'type' => 'pengeluaran',
            'amount' => $amount,
            'transaction_date' => $date,
        ]);
    }

    private function requestInsights(User $user, int $month = 12)
    {
        return $this->withToken($this->createToken($user))
            ->getJson("/api/v1/insights?month={$month}&year=2026");
    }

    private function createToken(User $user): string
    {
        return $user->createToken('insights-test')->plainTextToken;
    }
}
