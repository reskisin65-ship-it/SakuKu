<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class TransactionTemplate extends Model
{
    protected $fillable = [
        'user_id', 'wallet_id', 'category_id', 'name', 'type', 'amount', 'note',
    ];
}