<?php namespace M2\Realty\Controllers;

use Backend\Classes\Controller;
use Backend\Facades\Backend;
use Backend\Facades\BackendMenu;
use Illuminate\Support\Facades\Redirect;
use M2\Realty\Models\PromoBoxes as PromoBoxesModel;

class PromoBoxes extends Controller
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
        $record = PromoBoxesModel::first() ?: PromoBoxesModel::create();

        return Redirect::to(
            Backend::url('m2/realty/promoboxes/update/' . $record->id)
        );
    }
}
