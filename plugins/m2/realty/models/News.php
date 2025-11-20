<?php namespace M2\Realty\Models;

use Model;
use Winter\Storm\Database\Builder;

class News extends Model
{
    protected $table = 'm2_news';

    protected $dates = ['published_at'];

    protected $fillable = [
        'title',
        'slug',
        'excerpt',
        'content',
        'is_published',
        'published_at',
    ];

    public $attachOne = [
        'image' => 'System\Models\File',
    ];

    public function scopePublished(Builder $query)
    {
        return $query
            ->where('is_published', true);
    }
}
