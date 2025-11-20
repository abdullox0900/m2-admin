<?php namespace M2\Realty\Models;

use Model;

class Contact extends Model
{
    protected $table = 'm2_contacts';

    protected $fillable = [
        'phone',
        'address',
        'socials',
    ];

    public function getSocialsAttribute($value)
    {
        return $value ? json_decode($value, true) : [];
    }

    public function setSocialsAttribute($value)
    {
        if (is_array($value)) {
            $value = json_encode($value);
        }

        $this->attributes['socials'] = $value;
    }
}
