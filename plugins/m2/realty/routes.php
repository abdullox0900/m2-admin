<?php

use Illuminate\Support\Facades\Route;
use Illuminate\Support\Facades\Response;
use Illuminate\Support\Facades\Validator;
use M2\Realty\Models\Hero;
use M2\Realty\Models\News;
use M2\Realty\Models\PromoBoxes;
use M2\Realty\Models\Video;
use M2\Realty\Models\SubscribeSection;
use M2\Realty\Models\Subscription;
use M2\Realty\Models\City;
use M2\Realty\Models\Office;
use M2\Realty\Models\Complex;
use M2\Realty\Models\Contact;

// If frontend uses different origin, enable CORS.
// README: Expose simple JSON endpoints; configure CORS headers if these routes are consumed by a cross-origin frontend.

Route::get('api/hero', function () {
    $hero = Hero::with('image')->first();

    if (!$hero) {
        return Response::json(['message' => 'Hero not found'], 404);
    }

    $image = $hero->image;

    return Response::json([
        'id' => $hero->id,
        'image' => $image ? url($image->getPath()) : null,
        'image_thumb' => $image ? url($image->getThumb(800, 400, ['mode' => 'crop'])) : null,
        'created_at' => $hero->created_at,
        'updated_at' => $hero->updated_at,
    ], 200, [], JSON_UNESCAPED_SLASHES);
});

Route::get('api/promo-boxes', function () {
    $promo = PromoBoxes::first();

    $format = function ($title = null, $description = null) {
        return [
            'title' => $title,
            'description' => $description,
        ];
    };

    if (!$promo) {
        return Response::json([
            'box_1' => $format(),
            'box_2' => $format(),
            'box_3' => $format(),
        ], 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
    }

    return Response::json([
        'box_1' => $format($promo->box_1_title, $promo->box_1_description),
        'box_2' => $format($promo->box_2_title, $promo->box_2_description),
        'box_3' => $format($promo->box_3_title, $promo->box_3_description),
    ], 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
});

Route::get('api/news', function () {
    $newsItems = News::published()
        ->orderBy('published_at', 'desc')
        ->get()
        ->map(function (News $news) {
            $image = $news->image;

            return [
                'id' => $news->id,
                'title' => $news->title,
                'slug' => $news->slug,
                'excerpt' => $news->excerpt,
                'content' => $news->content,
                'image' => $image ? url($image->getPath()) : null,
                'published_at' => optional($news->published_at)->toIso8601String(),
                'created_at' => optional($news->created_at)->toIso8601String(),
                'updated_at' => optional($news->updated_at)->toIso8601String(),
            ];
        });

    return Response::json($newsItems, 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
});

Route::get('api/videos', function () {
    $videos = Video::published()
        ->orderBy('published_at', 'desc')
        ->get()
        ->map(function (Video $video) {
            $cover = $video->cover;
            $videoFile = $video->video_file;

            return [
                'id' => $video->id,
                'title' => $video->title,
                'cover' => $cover ? url($cover->getPath()) : null,
                'video' => $video->video_url ?: ($videoFile ? url($videoFile->getPath()) : null),
                'published_at' => optional($video->published_at)->toIso8601String(),
                'created_at' => optional($video->created_at)->toIso8601String(),
            ];
        });

    return Response::json($videos, 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
});

Route::get('api/subscribe-section', function () {
    $section = SubscribeSection::first();

    $payload = [
        'title' => null,
        'description_1' => null,
        'description_2' => null,
    ];

    if ($section) {
        $payload['title'] = $section->title;
        $payload['description_1'] = $section->description_1;
        $payload['description_2'] = $section->description_2;
    }

    return Response::json($payload, 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
});

Route::get('api/cities', function () {
    $cities = City::active()->get(['id', 'name', 'slug']);

    return Response::json($cities, 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
});

Route::get('api/offices', function () {
    $offices = Office::active()->get();

    $data = $offices->map(function (Office $office) {
        $image = $office->image;

        return [
            'id' => $office->id,
            'name' => $office->name,
            'phone' => $office->phone,
            'address' => $office->address,
            'working_hours' => $office->working_hours,
            'latitude' => $office->latitude,
            'longitude' => $office->longitude,
            'image' => $image ? url($image->getPath()) : null,
            'created_at' => optional($office->created_at)->toIso8601String(),
        ];
    });

    return Response::json($data, 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
});

Route::get('api/complexes', function () {
    $complexes = Complex::published()->get();

    $data = $complexes->map(function (Complex $complex) {
        $image = $complex->image;

        return [
            'id' => $complex->id,
            'title' => $complex->title,
            'slug' => $complex->slug,
            'price' => $complex->price,
            'price_label' => $complex->price_label,
            'image' => $image ? url($image->getPath()) : null,
            'location' => $complex->location,
            'tags' => $complex->tags_array,
            'published_at' => optional($complex->published_at)->toIso8601String(),
            'created_at' => optional($complex->created_at)->toIso8601String(),
        ];
    });

    return Response::json($data, 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
});

Route::post('api/subscribe', function () {
    $validator = Validator::make(request()->all(), [
        'email' => 'required|email',
    ]);

    if ($validator->fails()) {
        return Response::json([
            'success' => false,
            'errors' => $validator->errors(),
        ], 422);
    }

    $subscription = Subscription::create([
        'email' => request('email'),
    ]);

    return Response::json([
        'success' => true,
        'id' => $subscription->id,
    ], 201);
});

Route::get('api/contact', function () {
    $contact = Contact::first();

    return Response::json([
        'phone' => optional($contact)->phone,
        'address' => optional($contact)->address,
        'socials' => $contact ? $contact->socials : [],
    ], 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
});
