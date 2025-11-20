#!/usr/bin/env bash
set -euo pipefail

MYSQL_USER=${MYSQL_USER:-root}
MYSQL_PASS=${MYSQL_PASS:-}
DB_NAME=${DB_NAME:-m2}

require_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "[ERROR] Required command '$1' not found. Install it, then rerun." >&2
        exit 1
    }
}

require_cmd php
require_cmd mysql
require_cmd curl

PLUGIN_ROOT="plugins/m2/realty"

echo "[1/7] Creating directories..."
mkdir -p "$PLUGIN_ROOT/updates/v1.0.7" \
         "$PLUGIN_ROOT/models" \
         "$PLUGIN_ROOT/controllers/subscriptions" \
         "$PLUGIN_ROOT/setup"

write_file() {
    local path="$1"
    local contents="$2"
    printf "%s" "$contents" > "$path"
    chmod 644 "$path"
    echo "  - wrote $path"
}

echo "[2/7] Writing plugin files..."

write_file "$PLUGIN_ROOT/updates/v1.0.7/create_subscriptions_table.php" "<?php namespace M2\\Realty\\Updates;

use Schema;
use Winter\\Storm\\Database\\Updates\\Migration;

class CreateSubscriptionsTable extends Migration
{
    public function up()
    {
        Schema::create('m2_subscriptions', function (\$table) {
            \$table->increments('id');
            \$table->string('email');
            \$table->string('name')->nullable();
            \$table->string('ip')->nullable();
            \$table->text('meta')->nullable();
            \$table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('m2_subscriptions');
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
1.0.7:
    - Create Subscriptions Table
    - v1.0.7/create_subscriptions_table.php
"

write_file "$PLUGIN_ROOT/models/Subscription.php" "<?php namespace M2\\Realty\\Models;

use Model;

class Subscription extends Model
{
    protected \$table = 'm2_subscriptions';

    protected \$fillable = ['email'];
}
"

write_file "$PLUGIN_ROOT/controllers/Subscriptions.php" "<?php namespace M2\\Realty\\Controllers;

use Backend\\Classes\\Controller;
use Backend\\Facades\\BackendMenu;

class Subscriptions extends Controller
{
    public \$implement = [
        \\Backend\\Behaviors\\ListController::class,
        \\Backend\\Behaviors\\FormController::class,
    ];

    public \$listConfig = 'config_list.yaml';
    public \$formConfig = 'config_form.yaml';

    public function __construct()
    {
        parent::__construct();

        BackendMenu::setContext('M2.Realty', 'realty', 'subscriptions');
    }
}
"

write_file "$PLUGIN_ROOT/controllers/subscriptions/config_list.yaml" "list:
    columns:
        id:
            label: ID
            sortable: true
        email:
            label: Email
            searchable: true
            sortable: true
        created_at:
            label: Created
            type: datetime
            sortable: true
modelClass: M2\\Realty\\Models\\Subscription
title: Subscriptions
recordUrl: m2/realty/subscriptions/update/:id
noRecordsMessage: backend::lang.list.no_records
recordsPerPage: 20
toolbar:
    buttons: list_toolbar
    search:
        prompt: backend::lang.list.search_prompt
"

write_file "$PLUGIN_ROOT/controllers/subscriptions/config_form.yaml" "name: Subscriptions
modelClass: M2\\Realty\\Models\\Subscription
defaultRedirect: m2/realty/subscriptions
form:
    fields:
        email:
            label: Email
            type: text
            span: full
            attributes:
                readonly: readonly
        created_at:
            label: Created At
            type: text
            span: left
            attributes:
                readonly: readonly
        updated_at:
            label: Updated At
            type: text
            span: right
            attributes:
                readonly: readonly
create:
    title: 'Create Subscription'
    redirect: m2/realty/subscriptions/update/:id
    redirectClose: m2/realty/subscriptions
update:
    title: 'Edit Subscription'
    redirect: m2/realty/subscriptions
    redirectClose: m2/realty/subscriptions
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
                    'subscriptions' => [
                        'label' => 'Subscriptions',
                        'icon'  => 'icon-users',
                        'url'   => \\Backend::url('m2/realty/subscriptions')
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

cat <<'PHP' > "$PLUGIN_ROOT/routes.php"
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

// If frontend uses different origin, enable CORS (dev: use Access-Control-Allow-Origin header or middleware).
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
PHP
chmod 644 "$PLUGIN_ROOT/routes.php"

echo "[3/7] Clearing Winter cache..."
php artisan cache:clear

echo "[4/7] Running migrations..."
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
if grep -q "m2_subscriptions" <<< "$MYSQL_RESULT"; then
    echo "[OK] m2_subscriptions table found."
else
    echo "[WARN] m2_subscriptions table missing. Re-run php artisan winter:up or inspect migration output."
fi

echo "[6/7] Testing POST /api/subscribe..."
TEST_PAYLOAD='{"email":"test@example.com"}'
if RESPONSE=$(curl -sS -w "\nHTTP %{http_code}\n" -H "Content-Type: application/json" -d "$TEST_PAYLOAD" http://localhost:8000/api/subscribe); then
    echo "$RESPONSE"
else
    echo "[WARN] curl POST request failed."
fi

echo "[7/7] Final notes:"
echo " - Need maintenance mode? Run: php artisan winter:down"
echo "   WARNING: This will block visitors until you run php artisan winter:up again. It never deletes data, but double-check before using."
echo " - To manage backend accounts: php artisan winter:passwd"
echo " - Review the new Subscriptions menu under Realty in the backend."

echo "Setup finished."
