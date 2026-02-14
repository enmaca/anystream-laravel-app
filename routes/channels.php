<?php

use Illuminate\Support\Facades\Broadcast;

Broadcast::channel('{channel}', function ($user = null) {
    return app()->environment('production') ? $user !== null : true;
});
