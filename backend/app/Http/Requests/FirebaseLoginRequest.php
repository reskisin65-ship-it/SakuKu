<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class FirebaseLoginRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, array<int, string>>
     */
    public function rules(): array
    {
        return [
            'id_token' => ['required', 'string', 'regex:/\S/'],
        ];
    }
}
