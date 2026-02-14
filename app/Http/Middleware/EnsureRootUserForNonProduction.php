<?php

namespace App\Http\Middleware;

use App\Models\User;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Symfony\Component\HttpFoundation\Response;

class EnsureRootUserForNonProduction
{
    /**
     * Root user ID for non-production environments.
     */
    private const ROOT_USER_ID = 0;

    /**
     * Default root user name when creating a fallback user.
     */
    private const ROOT_USER_NAME = 'Root User';

    /**
     * Default root user email when creating a fallback user.
     */
    private const ROOT_USER_EMAIL = 'root@localhost';

    /**
     * Handle an incoming request.
     *
     * In non-production environments, authenticate as root user (id 0) when no user is authenticated.
     * This allows CBQ commands/queries to have a real user_id without direct mutation.
     *
     * @param  \Closure(\Illuminate\Http\Request): (\Symfony\Component\HttpFoundation\Response)  $next
     */
    public function handle(Request $request, Closure $next): Response
    {
        // Only run in non-production environments
        if (app()->environment('production')) {
            return $next($request);
        }

        // If already authenticated, continue
        if (Auth::check()) {
            return $next($request);
        }

        // Try to login using the root user (id 0)
        if (!Auth::loginUsingId(self::ROOT_USER_ID)) {
            // If login fails (no user with id 0 in database),
            // create a minimal User instance and set it
            $rootUser = new User();
            $rootUser->id = self::ROOT_USER_ID;
            $rootUser->name = self::ROOT_USER_NAME;
            $rootUser->email = self::ROOT_USER_EMAIL;
            $rootUser->exists = false;

            Auth::setUser($rootUser);
        }

        return $next($request);
    }
}
