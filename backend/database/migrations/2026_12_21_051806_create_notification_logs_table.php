<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('notification_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('budget_id')->nullable()->constrained()->cascadeOnDelete();
            $table->string('type');
            $table->unsignedTinyInteger('threshold')->nullable();
            $table->date('notification_date')->nullable();
            $table->string('log_key')->unique();
            $table->timestamps();

            $table->index(['user_id', 'type', 'notification_date']);
            $table->index(['budget_id', 'threshold']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('notification_logs');
    }
};
