#!/usr/bin/env bash
set -euo pipefail

MYSQL_USER=${MYSQL_USER:-root}
MYSQL_PASS=${MYSQL_PASS:-}
DB_NAME=${DB_NAME:-m2}

require_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "[ERROR] Required command '$1' not found in PATH. Please install it and rerun." >&2
        exit 1
    fi
}

require_cmd php
require_cmd mysql
require_cmd curl

PLUGIN_ROOT="plugins/m2/realty"

echo "[1/7] Ensuring plugin directories exist..."
mkdir -p "$PLUGIN_ROOT/updates/v1.0.6" \
         "$PLUGIN_ROOT/models" \
         "$PLUGIN_ROOT/controllers/subscribesection" \
         "$PLUGIN_ROOT/setup"

write_file() {
    local file_path="$1"
    local content="$2"
    printf "%s" "$content" > "$file_path"
    chmod 644 "$file_path"
    echo "  - wrote $file_path"
}

echo "[2/7] Writing plugin files..."

write_file "$PLUGIN_ROOT/updates/v1.0.6/create_subscribe_section_table.php" "<?php namespace M2\\Realty\\Updates;

use Schema;
use Winter\\Storm\\Database\\Updates\\Migration;

class CreateSubscribeSectionTable extends Migration
{
    public function up()
    {
        Schema::create('m2_subscribe_section', function (\$table) {
            \$table->increments('id');
            \$table->string('title')->nullable();
            \$table->text('description_1')->nullable();
            \$table->text('description_2')->nullable();
            \$table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('m2_subscribe_section');
    }
}
"

write_file "$PLUGIN_ROOT/updates/version.yaml" "1.0.0: First version of realty
1.0.1:
    - Create Heroes Table
    - create_heroes_table.php
1.0.2:
    - Create Hero Boxes Table
    - remove_image_column_from_heroes_table.php
1.0.3:
    - Create Promo Boxes Table
    - v1.0.3/create_promo_boxes_table.php
1.0.4:
    - Create News Table
    - v1.0.4/create_news_table.php
1.0.5:
    - Create Videos Table
    - v1.0.5/create_videos_table.php
1.0.6:
    - Create Subscribe Section Table
    - v1.0.6/create_subscribe_section_table.php
"

write_file "$PLUGIN_ROOT/models/SubscribeSection.php" "<?php namespace M2\\Realty\\Models;

use Model;

class SubscribeSection extends Model
{
    protected \$table = 'm2_subscribe_section';

    protected \$fillable = [
        'title',
        'description_1',
        'description_2',
    ];
}
"

write_file "$PLUGIN_ROOT/controllers/SubscribeSection.php" "<?php namespace M2\\Realty\\Controllers;

use Backend\\Classes\\Controller;
use Backend\\Facades\\Backend;
use Backend\\Facades\\BackendMenu;
use Illuminate\\Support\\Facades\\Redirect;
use M2\\Realty\\Models\\SubscribeSection as SubscribeSectionModel;

class SubscribeSection extends Controller
{
    public \$implement = [
        \\Backend\\Behaviors\\FormController::class,
    ];

    public \$formConfig = 'config_form.yaml';

    public function __construct()
    {
        parent::__construct();

        BackendMenu::setContext('M2.Realty', 'realty', 'promo');
    }

    public function index()
    {
        \$record = SubscribeSectionModel::first() ?: SubscribeSectionModel::create();

        return Redirect::to(
            Backend::url('m2/realty/subscribesection/update/' . \$record->id)
        );
    }
}
"

write_file "$PLUGIN_ROOT/controllers/subscribesection/config_form.yaml" "modelClass: M2\\Realty\\Models\\SubscribeSection
name: Subscribe Section
create: false
edit:
    title: 'Subscribe Section'
    redirect: m2/realty/subscribesection
    redirectClose: m2/realty/subscribesection
form:
    fields:
        title:
            label: Title
            type: text
        description_1:
            label: 'Description 1'
            type: textarea
            size: large
        description_2:
            label: 'Description 2'
            type: textarea
            size: large
"

write_file "$PLUGIN_ROOT/Plugin.php" "<?php namespace M2\\Realty;

use System\\Classes\\PluginBase;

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
                'url'   => \\Backend::url('m2/realty/videos'),
                'icon'  => 'icon-building',
                'sideMenu' => [
                    'videos' => [
                        'label' => 'Videos',
                        'icon'  => 'icon-video-camera',
                        'url'   => \\Backend::url('m2/realty/videos')
                    ],
                    'news' => [
                        'label' => 'News',
                        'icon'  => 'icon-newspaper-o',
                        'url'   => \\Backend::url('m2/realty/news')
                    ],
                    'promo' => [
                        'label' => 'Promo Boxes',
                        'icon'  => 'icon-th-large',
                        'url'   => \\Backend::url('m2/realty/promoboxes')
                    ],
                    'subscribe' => [
                        'label' => 'Subscribe Section',
                        'icon'  => 'icon-envelope',
                        'url'   => \\Backend::url('m2/realty/subscribesection')
                    ],
                    'hero' => [
                        'label' => 'Hero Section',
                        'icon'  => 'icon-image',
                        'url'   => \\Backend::url('m2/realty/hero')
                    ],
                ]
            ]
        ];
    }
}
"

write_file "$PLUGIN_ROOT/routes.php" "<?php

use Illuminate\\Support\\Facades\\Route;
use Illuminate\\Support\\Facades\\Response;
use M2\\Realty\\Models\\Hero;
use M2\\Realty\\Models\\News;
use M2\\Realty\\Models\\PromoBoxes;
use M2\\Realty\\Models\\Video;
use M2\\Realty\\Models\\SubscribeSection;

// If frontend uses different origin, enable CORS (dev: use Access-Control-Allow-Origin header or middleware).
// README: Expose simple JSON endpoints; configure CORS headers if these routes are consumed by a cross-origin frontend.

Route::get('api/hero', function () {
    \$hero = Hero::with('image')->first();

    if (!\$hero) {
        return Response::json(['message' => 'Hero not found'], 404);
    }

    \$image = \$hero->image;

    return Response::json([
        'id' => \$hero->id,
        'image' => \$image ? url(\$image->getPath()) : null,
        'image_thumb' => \$image ? url(\$image->getThumb(800, 400, ['mode' => 'crop'])) : null,
        'created_at' => \$hero->created_at,
        'updated_at' => \$hero->updated_at,
    ], 200, [], JSON_UNESCAPED_SLASHES);
});

Route::get('api/promo-boxes', function () {
    \$promo = PromoBoxes::first();

    \$format = function (\$title = null, \$description = null) {
        return [
            'title' => \$title,
            'description' => \$description,
        ];
    };

    if (!\$promo) {
        return Response::json([
            'box_1' => \$format(),
            'box_2' => \$format(),
            'box_3' => \$format(),
        ], 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
    }

    return Response::json([
        'box_1' => \$format(\$promo->box_1_title, \$promo->box_1_description),
        'box_2' => \$format(\$promo->box_2_title, \$promo->box_2_description),
        'box_3' => \$format(\$promo->box_3_title, \$promo->box_3_description),
    ], 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
});

Route::get('api/news', function () {
    \$newsItems = News::published()
        ->orderBy('published_at', 'desc')
        ->get()
        ->map(function (News \$news) {
            \$image = \$news->image;

            return [
                'id' => \$news->id,
                'title' => \$news->title,
                'slug' => \$news->slug,
                'excerpt' => \$news->excerpt,
                'content' => \$news->content,
                'image' => \$image ? url(\$image->getPath()) : null,
                'published_at' => optional(\$news->published_at)->toIso8601String(),
                'created_at' => optional(\$news->created_at)->toIso8601String(),
                'updated_at' => optional(\$news->updated_at)->toIso8601String(),
            ];
        });

    return Response::json(\$newsItems, 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
});

Route::get('api/videos', function () {
    \$videos = Video::published()
        ->orderBy('published_at', 'desc')
        ->get()
        ->map(function (Video \$video) {
            \$cover = \$video->cover;
            \$videoFile = \$video->video_file;

            return [
                'id' => \$video->id,
                'title' => \$video->title,
                'cover' => \$cover ? url(\$cover->getPath()) : null,
                'video' => \$video->video_url ?: (\$videoFile ? url(\$videoFile->getPath()) : null),
                'published_at' => optional(\$video->published_at)->toIso8601String(),
                'created_at' => optional(\$video->created_at)->toIso8601String(),
            ];
        });

    return Response::json(\$videos, 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
});

Route::get('api/subscribe-section', function () {
    \$section = SubscribeSection::first();

    \$payload = [
        'title' => null,
        'description_1' => null,
        'description_2' => null,
    ];

    if (\$section) {
        \$payload['title'] = \$section->title;
        \$payload['description_1'] = \$section->description_1;
        \$payload['description_2'] = \$section->description_2;
    }

    return Response::json(\$payload, 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
});
"

echo "[3/7] Clearing Winter cache..."
php artisan cache:clear

echo "[4/7] Running migrations (php artisan winter:up)..."
WINTER_OUTPUT=$(php artisan winter:up 2>&1 || true)
echo "$WINTER_OUTPUT"

echo "[5/7] Checking database tables..."
MYSQL_ARGS=(-u "$MYSQL_USER")
if [[ -n "$MYSQL_PASS" ]]; then
    MYSQL_ARGS+=(-p"$MYSQL_PASS")
fi
MYSQL_ARGS+=(-e "USE \`$DB_NAME\`; SHOW TABLES;")
MYSQL_RESULT=$(mysql "${MYSQL_ARGS[@]}" 2>&1 || true)
echo "$MYSQL_RESULT"
if grep -q "m2_subscribe_section" <<< "$MYSQL_RESULT"; then
    echo "[OK] m2_subscribe_section table detected."
else
    echo "[WARN] m2_subscribe_section table not found. Re-run php artisan winter:up or inspect migration output."
fi

echo "[6/7] Testing API endpoint..."
if RESPONSE=$(curl -sS -w "\nHTTP %{http_code}\n" http://localhost:8000/api/subscribe-section); then
    echo "$RESPONSE"
else
    echo "[WARN] curl request to /api/subscribe-section failed."
fi

echo "[7/7] Final notes:"
echo " - To put the site into maintenance mode manually, run: php artisan winter:down"
echo "   WARNING: Only use winter:down when you intend to block visitors; it never deletes data but will require php artisan winter:up to exit maintenance."
echo " - To create or reset an admin user: php artisan winter:passwd"
echo " - Review the Subscribe Section entry under the Realty menu in the backend."

echo "Setup complete."
