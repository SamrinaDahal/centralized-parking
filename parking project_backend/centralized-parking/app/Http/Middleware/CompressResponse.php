<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

// Gzip larger API responses. Used on the token-authenticated API only.
class CompressResponse
{
    public function handle(Request $request, Closure $next): Response
    {
        $response = $next($request);
        $content = $response->getContent();

        if (
            ! function_exists('gzencode')
            || ! is_string($content)
            || strlen($content) < 1024
            || $response->headers->has('Content-Encoding')
            || ! in_array('gzip', $request->getEncodings(), true)
        ) {
            return $response;
        }

        $response->setContent(gzencode($content, 5));
        $response->headers->set('Content-Encoding', 'gzip');
        $response->headers->set('Content-Length', (string) strlen($response->getContent()));
        $response->setVary('Accept-Encoding', false);

        return $response;
    }
}
