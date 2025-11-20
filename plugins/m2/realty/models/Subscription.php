<?php namespace M2\Realty\Models;

use Model;

class Subscription extends Model
{
    protected $table = 'm2_subscriptions';

    protected $fillable = ['email'];
}
