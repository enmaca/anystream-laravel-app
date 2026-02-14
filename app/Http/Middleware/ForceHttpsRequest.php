<?php
namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;

class ForceHttpsRequest
{
    public function handle(Request $request, Closure $next)
    {
        // Si el proxy dijo que fue HTTPS, forzamos la request a segura
        if ($request->header('X-Forwarded-Proto') === 'https') {
            $request->server->set('HTTPS', 'on');
        }

        return $next($request);
    }
}
