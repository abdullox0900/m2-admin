<?php

namespace M2\Realty\Controllers;

use Backend\Classes\Controller;
use Backend\Facades\BackendMenu;

/**
 * Hero Backend Controller
 */
class Hero extends Controller
{
    /**
     * @var array Behaviors that are implemented by this controller.
     */
    public $implement = [
        \Backend\Behaviors\FormController::class,
        \Backend\Behaviors\ListController::class,
    ];

    /**
     * @var array Permissions required to view this page.
     */
    protected $requiredPermissions = [
        'm2.realty.hero.manage_all',
    ];
}
