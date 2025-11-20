<?php namespace M2\Realty;

use System\Classes\PluginBase;

class Plugin extends PluginBase
{
    public function pluginDetails()
    {
        return [
            'name' => 'M2 Realty',
            'description' => 'Управление контентом для сайта M2',
            'author' => 'M2',
            'icon' => 'icon-building'
        ];
    }

    public function registerNavigation()
    {
        return [
            'realty' => [
                'label' => 'Недвижимость',
                'url'   => \Backend::url('m2/realty/videos'),
                'icon'  => 'icon-building',
                'sideMenu' => [
                    'videos' => [
                        'label' => 'Videos',
                        'icon'  => 'icon-video-camera',
                        'url'   => \Backend::url('m2/realty/videos')
                    ],
                    'news' => [
                        'label' => 'News',
                        'icon'  => 'icon-newspaper-o',
                        'url'   => \Backend::url('m2/realty/news')
                    ],
                    'complexes' => [
                        'label' => 'Complexes',
                        'icon'  => 'icon-home',
                        'url'   => \Backend::url('m2/realty/complexes')
                    ],
                    'offices' => [
                        'label' => 'Offices',
                        'icon'  => 'icon-building',
                        'url'   => \Backend::url('m2/realty/offices')
                    ],
                    'cities' => [
                        'label' => 'Cities',
                        'icon'  => 'icon-globe',
                        'url'   => \Backend::url('m2/realty/cities')
                    ],
                    'promo' => [
                        'label' => 'Promo Boxes',
                        'icon'  => 'icon-th-large',
                        'url'   => \Backend::url('m2/realty/promoboxes')
                    ],
                    'subscribe' => [
                        'label' => 'Subscribe Section',
                        'icon'  => 'icon-envelope',
                        'url'   => \Backend::url('m2/realty/subscribesection')
                    ],
                    'subscriptions' => [
                        'label' => 'Subscriptions',
                        'icon'  => 'icon-users',
                        'url'   => \Backend::url('m2/realty/subscriptions')
                    ],
                    'contact' => [
                        'label' => 'Contact Info',
                        'icon'  => 'icon-phone',
                        'url'   => \Backend::url('m2/realty/contact')
                    ],
                    'hero' => [
                        'label' => 'Hero Section',
                        'icon'  => 'icon-image',
                        'url'   => \Backend::url('m2/realty/hero')
                    ],
                ]
            ]
        ];
    }
}
