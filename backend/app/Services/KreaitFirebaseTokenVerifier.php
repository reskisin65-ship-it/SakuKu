<?php

namespace App\Services;

use App\Contracts\FirebaseTokenVerifier;
use App\Exceptions\InvalidFirebaseTokenException;
use Kreait\Firebase\Contract\Auth;
use Kreait\Firebase\Exception\Auth\FailedToVerifyToken;

final class KreaitFirebaseTokenVerifier implements FirebaseTokenVerifier
{
    public function __construct(private readonly Auth $auth)
    {
    }

    public function verify(string $idToken): FirebaseIdentity
    {
        try {
            $token = $this->auth->verifyIdToken($idToken);
        } catch (FailedToVerifyToken) {
            throw new InvalidFirebaseTokenException();
        }

        $claims = $token->claims()->all();
        $uid = $claims['sub'] ?? null;
        $email = $claims['email'] ?? null;

        if (! is_string($uid) || $uid === '' || ! is_string($email) || $email === '') {
            throw new InvalidFirebaseTokenException();
        }

        $name = $claims['name'] ?? null;
        $photoUrl = $claims['picture'] ?? null;

        return new FirebaseIdentity(
            uid: $uid,
            email: $email,
            name: is_string($name) && $name !== '' ? $name : null,
            photoUrl: is_string($photoUrl) && $photoUrl !== '' ? $photoUrl : null,
        );
    }
}
