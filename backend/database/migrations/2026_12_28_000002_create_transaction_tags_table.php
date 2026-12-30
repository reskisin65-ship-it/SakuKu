<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
    public function up(): void {
        Schema::create('transaction_tags', function (Blueprint $t) {
            $t->id();
            $t->foreignId('transaction_id')->constrained()->cascadeOnDelete();
            $t->string('name', 30);
            $t->unique(['transaction_id', 'name']);
        });
    }
    public function down(): void { Schema::dropIfExists('transaction_tags'); }
};
