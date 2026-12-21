<?php

namespace App\Services;

final readonly class FcmSendResult
{
    /**
     * @param  array<int, string>  $unknownTokens
     */
    public function __construct(
        public int $sentCount,
        public array $unknownTokens = [],
    ) {}
}
