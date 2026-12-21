<?php

namespace App\Http\Middleware;

use App\Http\Responses\ApiResponse;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

final class EnsureUserIsAdmin
{
    public function handle(Request $request, Closure $next): Response
    {
        if ($request->user()?->role?->name !== 'admin') {
            return ApiResponse::error(
                'Akses Administrator diperlukan.',
                [],
                403,
            );
        }

        return $next($request);
    }
}
