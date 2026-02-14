<?php

namespace App\Http\Controllers;

use App\Services\UxmalSkeletonAppService;
use Illuminate\Contracts\Auth\Authenticatable;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Http\Request;
use Illuminate\Routing\Controller as BaseController;
use Illuminate\Support\Facades\Auth;
use Uxmal\Backoffice\Layouts\MasterLayout;
use Uxmal\Backoffice\Layouts\MasterLayout\TopBarActionButton;
use Uxmal\Backoffice\UI\Icon;
use Uxmal\Backoffice\UI\SideMenu;

abstract class Controller extends BaseController
{
    protected UxmalSkeletonAppService $uxmalService;

    /**
     * Authenticated user info shared with inheriting controllers.
     *
     * Available fields:
     * - `id`: unique identifier.
     * - `name`: display name.
     * - `email`: primary email address.
     * - `avatar`: avatar image URL or null.
     * - `roles`: role collection exposing `display_name`.
     *
     * @var \Illuminate\Contracts\Auth\Authenticatable|null
     */
    protected ?Authenticatable $authenticatedUser = null;

    public function __construct(UxmalSkeletonAppService $uxmalService)
    {
        $this->uxmalService = $uxmalService;

        $this->middleware(function (Request $request, $next) {
            $this->authenticatedUser = $request->user();

            return $next($request);
        });
    }

    /**
     * Resolve and cache the authenticated user from the current request.
     */
    protected function resolveAuthenticatedUser(Request $request): ?Authenticatable
    {
        if ($this->authenticatedUser instanceof Authenticatable) {
            return $this->authenticatedUser;
        }

        $this->authenticatedUser = $request->user();

        return $this->authenticatedUser;
    }

    final protected function buildMasterLayout(Request $request, MasterLayout $layout)
    {
        // Merge the title MENU with the side menu items
        $sideMenu = array_merge([SideMenu::title('MENU')], $this->uxmalService->getSideMenuItems());
        $layout->setMenuItems($sideMenu);

        $user = $this->resolveAuthenticatedUser($request);

        if (!$user && app()->environment() !== 'local') {
            Auth::logout();

            if ($request->hasSession()) {
                $request->session()->invalidate();
                $request->session()->regenerateToken();
            }

            $layout->addTopBarActionButton(
                TopBarActionButton::user(
                    $user->name ?? config('app.name', 'Usuario'),
                    $user->avatar ?? 'https://ui-avatars.com/api/?name=' . urlencode($user->name ?? config('app.name', 'Usuario')),
                    $user->roles->first()?->display_name ?? 'Staff',
                    items: [
                        ['name' => 'logout', 'icon' => Icon::mdi('logout'), 'route' => '/logout', 'label' => 'Cerrar sesión'],
                    ]
                )
            );

            throw new HttpResponseException(
                redirect()->to('/login')
            );
        }

        if (isset($user->hashid)) {
            $layout->setAuthenticatedUser($user->hash);
        }

        $layout->addTopBarActionButton(TopBarActionButton::ThemeMode());

        // Add the top bar actions
        $topBarActions = $this->uxmalService->getTopBarActions();
        foreach ($topBarActions as $topBarAction) {
            $layout->addTopBarActionButton($topBarAction);
        }

        $environment = app()->environment();
        $year = date('Y');
        $version = app()->version();
        $copyright = $year . " © UxmalTech";

        $layout->setVersion(config('app.name') . ' ' . $version . ($environment !== 'production' ? ' [' . $environment . ']' : ''));
        $layout->setCopyright($copyright);
    }
}
