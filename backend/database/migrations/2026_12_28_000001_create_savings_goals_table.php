<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
    public function up(): void {
        Schema::create('savings_goals', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('name', 100);
            $t->decimal('target_amount', 15, 2);
            $t->decimal('saved_amount', 15, 2)->default(0);
            $t->date('target_date');
            $t->timestamps();
        });
    }
    public function down(): void { Schema::dropIfExists('savings_goals'); }
};
