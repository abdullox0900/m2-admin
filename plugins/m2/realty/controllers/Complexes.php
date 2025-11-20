<?php namespace M2\Realty\Controllers;

use Backend\Classes\Controller;
use Backend\Facades\BackendMenu;

class Complexes extends Controller
{
    public $implement = [
        \Backend\Behaviors\FormController::class,
        \Backend\Behaviors\ListController::class,
    ];

    public $formConfig = 'config_form.yaml';
    public $listConfig = 'config_list.yaml';

    public function __construct()
    {
        parent::__construct();

        BackendMenu::setContext('M2.Realty', 'realty', 'complexes');
    }
}
