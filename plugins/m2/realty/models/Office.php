<?php namespace M2\Realty\Models;

use Model;
use Winter\Storm\Database\Builder;

class Office extends Model
{
    protected $table = 'm2_offices';

    protected $fillable = [
        'name',
        'phone',
        'address',
        'working_hours',
        'latitude',
        'longitude',
        'is_active',
    ];

    public $attachOne = [
        'image' => 'System\Models\File',
    ];

    protected $casts = [
        'latitude' => 'float',
        'longitude' => 'float',
        'is_active' => 'boolean',
    ];

    public function scopeActive(Builder $query)
    {
        return $query
            ->where('is_active', true)
            ->orderBy('name');
    }

    public function setLatitudeAttribute($value)
    {
        $this->attributes['latitude'] = is_numeric($value) ? $value : null;
    }

    public function setLongitudeAttribute($value)
    {
        $this->attributes['longitude'] = is_numeric($value) ? $value : null;
    }
}
