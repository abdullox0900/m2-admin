<?php namespace M2\Realty\Models;

use Model;

class SubscribeSection extends Model
{
    protected $table = 'm2_subscribe_section';

    protected $fillable = [
        'title',
        'description_1',
        'description_2',
    ];
}
