<?php namespace M2\Realty\Controllers;

use Backend\Classes\Controller;
use Backend\Facades\BackendMenu;
use M2\Realty\Models\Subscription;

class Subscriptions extends Controller
{
    public $implement = [
        \Backend\Behaviors\ListController::class,
        \Backend\Behaviors\FormController::class,
    ];

    public $listConfig = 'config_list.yaml';
    public $formConfig = 'config_form.yaml';

    public function __construct()
    {
        parent::__construct();

        BackendMenu::setContext('M2.Realty', 'realty', 'subscriptions');
    }

    public function index()
    {
        return $this->asExtension('ListController')->index();
    }
}
