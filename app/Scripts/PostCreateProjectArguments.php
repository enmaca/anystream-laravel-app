<?php

namespace App\Scripts;

use Composer\Script\Event;

class PostCreateProjectArguments
{
    public static function handle(Event $event): void
    {
        echo "App\Scripts\PostCreateProjectArguments::handle (start).\n";

        $rootPath = dirname(__DIR__, 2);
        $dockerDir = $rootPath . '/resources/docker';
        $imageNamePath = $dockerDir . '/IMAGE-NAME';

        if (is_dir($dockerDir)) {
            $projectName = basename($rootPath);
            $slug = strtolower(preg_replace('/[^a-z0-9]+/i', '-', $projectName));
            $slug = trim($slug, '-');
            if ($slug === '') {
                $slug = 'laravel-app';
            }

            file_put_contents($imageNamePath, $slug . PHP_EOL);
            echo "Updated IMAGE-NAME to '{$slug}'.\n";
        } else {
            echo "Skipping IMAGE-NAME update; resources/docker not found.\n";
        }

        echo "App\Scripts\PostCreateProjectArguments::handle (end).\n";
    }
}
