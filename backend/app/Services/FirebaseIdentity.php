<?php

namespace App\Services;

final readonly class FirebaseIdentity
{
    public function __construct(
        public string $uid,
        public string $email,
        public ?string $name,
        public ?string $photoUrl,
    ) {
    }
}
