<?php namespace M2\Realty\Models;

use Model;

class Hero extends Model
{
    public $table = 'm2_heroes';

    public $attachOne = [
        'image' => 'System\Models\File'
    ];
}
