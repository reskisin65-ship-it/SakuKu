<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('budgets', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('category_id')->constrained()->restrictOnDelete();
            $table->unsignedTinyInteger('month');
            $table->unsignedSmallInteger('year');
            $table->decimal('amount_limit', 15, 2);
            $table->timestamps();

            $table->unique(['user_id', 'category_id', 'month', 'year']);
            $table->index(['user_id', 'year', 'month']);
        });

        if (DB::getDriverName() === 'mysql') {
            DB::statement(
                'ALTER TABLE budgets ADD CONSTRAINT budgets_month_range CHECK (month BETWEEN 1 AND 12)'
            );
            DB::statement(
                'ALTER TABLE budgets ADD CONSTRAINT budgets_amount_limit_positive CHECK (amount_limit > 0)'
            );
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('budgets');
    }
};
