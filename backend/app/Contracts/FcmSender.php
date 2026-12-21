<?php

namespace App\Contracts;

use App\Services\FcmSendResult;

interface FcmSender
{
    /**
     * @param  array<int, string>  $tokens
     * @param  array<string, string>  $data
     */
    public function send(
        array $tokens,
        string $title,
        string $body,
        array $data,
    ): FcmSendResult;
}
