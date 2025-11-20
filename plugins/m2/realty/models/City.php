<?php namespace M2\Realty\Models;

use Model;
use Winter\Storm\Database\Builder;

class City extends Model
{
    protected $table = 'm2_cities';

    protected $fillable = [
        'name',
        'slug',
        'is_active',
        'sort_order',
    ];

    public function scopeActive(Builder $query)
    {
        return $query
            ->where('is_active', true)
            ->orderBy('sort_order')
            ->orderBy('name');
    }
}
