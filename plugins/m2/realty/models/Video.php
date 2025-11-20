<?php namespace M2\Realty\Models;

use Model;
use Winter\Storm\Database\Builder;

class Video extends Model
{
    protected $table = 'm2_videos';

    protected $fillable = [
        'title',
        'slug',
        'video_url',
        'is_published',
        'published_at',
    ];

    protected $dates = [
        'published_at',
        'created_at',
        'updated_at',
    ];

    public $attachOne = [
        'cover' => 'System\Models\File',
        'video_file' => 'System\Models\File',
    ];

    protected $appends = [
        'cover_url',
        'video_source_url',
    ];

    public function scopePublished(Builder $query)
    {
        return $query->where('is_published', true);
    }

    public function getCoverUrlAttribute()
    {
        return $this->cover ? url($this->cover->getPath()) : null;
    }

    public function getVideoSourceUrlAttribute()
    {
        if (!empty($this->video_url)) {
            return $this->video_url;
        }

        if ($this->video_file) {
            return url($this->video_file->getPath());
        }

        return null;
    }
}
