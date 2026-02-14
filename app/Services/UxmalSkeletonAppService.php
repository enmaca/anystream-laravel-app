<?php

namespace App\Services;

use Illuminate\Support\Facades\Broadcast;
use Uxmal\Backoffice\Layouts\MasterLayout;

class UxmalSkeletonAppService
{
    private array $sideMenuItems = [];

    private array $topBarActions = [];

    /**
     * Register any application services.
     */
    public function getLayout(): string
    {
        return MasterLayout::class;
    }

    /**
     * Bootstrap any application services.
     */
    public function register(object $object, string $type = null): void
    {

        if ($type === null) {
            $type = get_class($object);
        }

        match ($type) {
            'Uxmal\Backoffice\UI\SideMenu\Item' => $this->addToSideMenu([$object]),
            'Uxmal\Backoffice\Layouts\MasterLayout\TopBarActionButton' => $this->addTopBarAction([$object]),
        };
    }

    public function boot(): void
    {
        Broadcast::routes(['middleware' => ['web']]);
        require base_path('routes/channels.php');
    }

    private function addToSideMenu(array $items): void
    {
        $this->sideMenuItems = array_merge($items, $this->sideMenuItems);
    }

    public function getSideMenuItems(): array
    {
        return $this->sideMenuItems;
    }

    private function addTopBarAction(array $items): void
    {
        $this->topBarActions = array_merge($this->topBarActions, $items);
    }

    public function getTopBarActions(): array
    {
        return $this->topBarActions;
    }
}
