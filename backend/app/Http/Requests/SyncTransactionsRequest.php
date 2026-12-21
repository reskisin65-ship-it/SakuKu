<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class SyncTransactionsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, array<int, mixed>>
     */
    public function rules(): array
    {
        return [
            'items' => ['required', 'array', 'max:50'],
        ];
    }
}
