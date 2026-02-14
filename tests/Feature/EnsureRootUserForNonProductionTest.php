<?php

use App\Http\Middleware\EnsureRootUserForNonProduction;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;

beforeEach(function () {
    // Ensure we're testing in a non-production environment
    config(['app.env' => 'testing']);
});

it('authenticates root user when unauthenticated in non-production', function () {
    // Ensure no user is authenticated
    Auth::logout();
    expect(Auth::check())->toBeFalse();

    // Create a request
    $request = Request::create('/test', 'GET');

    // Create middleware instance
    $middleware = new EnsureRootUserForNonProduction();

    // Execute middleware
    $middleware->handle($request, function ($req) {
        // After middleware, user should be authenticated
        expect(Auth::check())->toBeTrue();
        expect(Auth::id())->toBe(0);
        expect(Auth::user()->name)->toBe('Root User');
        expect(Auth::user()->email)->toBe('root@localhost');

        return response('OK');
    });
});

it('preserves existing authentication in non-production', function () {
    // Create and authenticate a user
    $user = new User();
    $user->id = 1;
    $user->name = 'Test User';
    $user->email = 'test@example.com';
    $user->exists = false;
    Auth::setUser($user);

    expect(Auth::check())->toBeTrue();
    expect(Auth::id())->toBe(1);

    // Create a request
    $request = Request::create('/test', 'GET');

    // Create middleware instance
    $middleware = new EnsureRootUserForNonProduction();

    // Execute middleware
    $middleware->handle($request, function ($req) {
        // User should remain the same
        expect(Auth::check())->toBeTrue();
        expect(Auth::id())->toBe(1);
        expect(Auth::user()->name)->toBe('Test User');

        return response('OK');
    });
});

it('does nothing in production environment', function () {
    // Set environment to production
    config(['app.env' => 'production']);

    // Ensure no user is authenticated
    Auth::logout();
    expect(Auth::check())->toBeFalse();

    // Create a request
    $request = Request::create('/test', 'GET');

    // Create middleware instance
    $middleware = new EnsureRootUserForNonProduction();

    // Execute middleware
    $middleware->handle($request, function ($req) {
        // User should still not be authenticated in production
        expect(Auth::check())->toBeFalse();

        return response('OK');
    });
});
