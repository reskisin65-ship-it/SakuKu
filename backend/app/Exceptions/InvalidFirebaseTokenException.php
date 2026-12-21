<?php

namespace App\Exceptions;

use RuntimeException;

final class InvalidFirebaseTokenException extends RuntimeException
{
    public function __construct()
    {
        parent::__construct('Firebase ID Token tidak valid.');
    }
}
