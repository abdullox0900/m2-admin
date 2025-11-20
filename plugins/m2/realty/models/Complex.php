<?php namespace M2\Realty\Models;

use Model;
use Winter\Storm\Database\Builder;

class Complex extends Model
{
    protected $table = 'm2_complexes';

    protected $fillable = [
        'title',
        'slug',
        'price',
        'price_label',
        'location',
        'tags',
        'is_published',
        'published_at',
    ];

    protected $casts = [
        'is_published' => 'boolean',
    ];

    protected $dates = ['published_at'];

    public $attachOne = [
        'image' => 'System\Models\File',
    ];

    public function getTagsAttribute($value)
    {
        if (!$value) {
            return null;
        }

        $array = json_decode($value, true) ?: [];

        return implode(', ', $array);
    }

    public function getTagsArrayAttribute()
    {
        $value = $this->attributes['tags'] ?? null;

        return $value ? (json_decode($value, true) ?: []) : [];
    }

    public function setTagsAttribute($value)
    {
        if (is_string($value)) {
            $value = array_filter(array_map('trim', preg_split('/[,\n]+/', $value)));
        }

        $this->attributes['tags'] = $value ? json_encode(array_values($value)) : null;
    }

    public function scopePublished(Builder $query)
    {
        return $query
            ->where('is_published', true)
            ->where(function ($q) {
                $q->whereNull('published_at')
                    ->orWhere('published_at', '<=', now());
            })
            ->orderByDesc('published_at');
    }
}
