<?php namespace M2\Realty\Controllers;

use Backend\Classes\Controller;
use Backend\Facades\Backend;
use Backend\Facades\BackendMenu;
use Illuminate\Support\Facades\Redirect;
use M2\Realty\Models\SubscribeSection as SubscribeSectionModel;

class SubscribeSection extends Controller
{
    public $implement = [
        \Backend\Behaviors\FormController::class,
    ];

    public $formConfig = 'config_form.yaml';

    public function __construct()
    {
        parent::__construct();

        BackendMenu::setContext('M2.Realty', 'realty', 'promo');
    }

    public function index()
    {
        $record = SubscribeSectionModel::first() ?: SubscribeSectionModel::create();

        return Redirect::to(
            Backend::url('m2/realty/subscribesection/update/' . $record->id)
        );
    }
}
