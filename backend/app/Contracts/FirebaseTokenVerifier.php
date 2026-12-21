<?php

namespace App\Contracts;

use App\Exceptions\InvalidFirebaseTokenException;
use App\Services\FirebaseIdentity;

interface FirebaseTokenVerifier
{
    /**
     * @throws InvalidFirebaseTokenException
     */
    public function verify(string $idToken): FirebaseIdentity;
}
