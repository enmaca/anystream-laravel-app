<?php

namespace App\Providers;

use App\Services\UxmalSkeletonAppService;
use Illuminate\Support\ServiceProvider;
use Uxmal\Backoffice\Helpers\RegisterSelfRoutes;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        $this->app->singleton(UxmalSkeletonAppService::class);
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // Register UI controller routes automatically using RegisterSelfRoutes
        RegisterSelfRoutes::make(app_path('Domains'), 'App\\Domains\\')->register();

        // Register CBQ Commands and Queries automatically
        $registerCmdQry = app()->make('Uxmal\Backend\Helpers\RegisterCmdQry');
        $registerCmdQry->register(app_path('/Domains/'), [
            'middleware' => [],
        ]);
    }
}
