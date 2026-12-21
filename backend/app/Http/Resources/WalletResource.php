<?php

namespace App\Http\Resources;

use App\Models\Wallet;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Wallet */
final class WalletResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'type' => $this->type,
            'initial_balance' => (float) $this->initial_balance,
            'balance' => (float) ($this->balance ?? $this->initial_balance),
            'icon' => $this->icon,
            'color' => $this->color,
            'is_archived' => (bool) $this->is_archived,
        ];
    }
}
