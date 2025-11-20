<?php namespace M2\Realty\Models;

use Model;

class PromoBoxes extends Model
{
    protected $table = 'm2_promo_boxes';

    protected $fillable = [
        'box_1_title',
        'box_1_description',
        'box_2_title',
        'box_2_description',
        'box_3_title',
    ];
}
