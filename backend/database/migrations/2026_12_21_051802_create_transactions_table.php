<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('transactions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->restrictOnDelete();
            $table->foreignId('wallet_id')->constrained()->restrictOnDelete();
            $table->foreignId('category_id')->nullable()->constrained()->restrictOnDelete();
            $table->string('type');
            $table->decimal('amount', 15, 2);
            $table->timestamp('transaction_date');
            $table->text('note')->nullable();
            $table->string('receipt_path')->nullable();
            $table->string('client_uuid')->nullable();
            $table->string('transfer_group_id')->nullable();
            $table->timestamps();

            $table->unique(['user_id', 'client_uuid']);
            $table->index(['user_id', 'transaction_date']);
            $table->index(['wallet_id', 'transaction_date']);
            $table->index(['category_id', 'transaction_date']);
        });

        if (DB::getDriverName() === 'mysql') {
            DB::statement(
                'ALTER TABLE transactions ADD CONSTRAINT transactions_amount_positive CHECK (amount > 0)'
            );
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('transactions');
    }
};
