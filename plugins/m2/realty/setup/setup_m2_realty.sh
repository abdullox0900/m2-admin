#!/usr/bin/env bash
set -euo pipefail

MYSQL_USER=${MYSQL_USER:-root}
MYSQL_PASS=${MYSQL_PASS:-}
DB_NAME=${DB_NAME:-m2}

PLUGIN_ROOT="plugins/m2/realty"

echo "[1/7] Creating plugin directories..."
mkdir -p "$PLUGIN_ROOT/updates/v1.0.3" \
         "$PLUGIN_ROOT/updates/v1.0.4" \
         "$PLUGIN_ROOT/updates/v1.0.5" \
         "$PLUGIN_ROOT/models" \
         "$PLUGIN_ROOT/controllers/promoboxes" \
         "$PLUGIN_ROOT/controllers/news" \
         "$PLUGIN_ROOT/controllers/videos" \
         "$PLUGIN_ROOT/setup"

echo "[2/7] Writing plugin files..."

cat <<'EOF' > "$PLUGIN_ROOT/updates/v1.0.3/create_promo_boxes_table.php"
<?php namespace M2\Realty\Updates;

use Schema;
use Winter\Storm\Database\Updates\Migration;

class CreatePromoBoxesTable extends Migration
{
    public function up()
    {
        Schema::create('m2_promo_boxes', function ($table) {
            $table->increments('id');
            $table->string('box_1_title')->nullable();
            $table->text('box_1_description')->nullable();
            $table->string('box_2_title')->nullable();
            $table->text('box_2_description')->nullable();
            $table->string('box_3_title')->nullable();
            $table->text('box_3_description')->nullable();
            $table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('m2_promo_boxes');
    }
}
EOF

cat <<'EOF' > "$PLUGIN_ROOT/updates/v1.0.4/create_news_table.php"
<?php namespace M2\Realty\Updates;

use Schema;
use Winter\Storm\Database\Updates\Migration;

class CreateNewsTable extends Migration
{
    public function up()
    {
        Schema::create('m2_news', function ($table) {
            $table->increments('id');
            $table->string('title');
            $table->string('slug')->unique();
            $table->text('excerpt')->nullable();
            $table->text('content')->nullable();
            $table->boolean('is_published')->default(false);
            $table->timestamp('published_at')->nullable();
            $table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('m2_news');
    }
}
EOF

cat <<'EOF' > "$PLUGIN_ROOT/updates/v1.0.5/create_videos_table.php"
<?php namespace M2\Realty\Updates;

use Schema;
use Winter\Storm\Database\Updates\Migration;

class CreateVideosTable extends Migration
{
    public function up()
    {
        Schema::create('m2_videos', function ($table) {
            $table->increments('id');
            $table->string('title')->nullable();
            $table->string('slug')->nullable()->unique();
            $table->string('video_url')->nullable();
            $table->boolean('is_published')->default(false);
            $table->timestamp('published_at')->nullable();
            $table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('m2_videos');
    }
}
EOF

cat <<'EOF' > "$PLUGIN_ROOT/updates/version.yaml"
1.0.0: First version of realty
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
EOF

cat <<'EOF' > "$PLUGIN_ROOT/models/PromoBoxes.php"
<?php namespace M2\Realty\Models;

use Model;

class PromoBoxes extends Model
{
    protected $table = 'm2_promo_boxes';

    protected $fillable = [
        'box_1_title',
        'box_1_description',
        'box_2_title',
        'box_2_description',
        'box_3_title',
        'box_3_description',
    ];
}
EOF

cat <<'EOF' > "$PLUGIN_ROOT/models/News.php"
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
        return $query->where('is_published', true);
    }
}
EOF

cat <<'EOF' > "$PLUGIN_ROOT/models/Video.php"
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

    public function scopePublished(Builder $query)
    {
        return $query
            ->where('is_published', true)
            ->whereNotNull('published_at')
            ->where('published_at', '<=', now());
    }
}
EOF

cat <<'EOF' > "$PLUGIN_ROOT/controllers/PromoBoxes.php"
<?php namespace M2\Realty\Controllers;

use Backend\Classes\Controller;
use Backend\Facades\Backend;
use Backend\Facades\BackendMenu;
use Illuminate\Support\Facades\Redirect;
use M2\Realty\Models\PromoBoxes as PromoBoxesModel;

class PromoBoxes extends Controller
{
    public $implement = [
        \Backend\Behaviors\FormController::class,
    ];

    public $formConfig = 'config_form.yaml';

    public function __construct()
    {
        parent::__construct();

        BackendMenu::setContext('M2.Realty', 'realty', 'promo');
    }

    public function index()
    {
        $record = PromoBoxesModel::first() ?: PromoBoxesModel::create();

        return Redirect::to(
            Backend::url('m2/realty/promoboxes/update/' . $record->id)
        );
    }
}
EOF

cat <<'EOF' > "$PLUGIN_ROOT/controllers/promoboxes/config_form.yaml"
modelClass: M2\Realty\Models\PromoBoxes
name: Promo Boxes
defaultRedirect: m2/realty/promoboxes
create: false
edit:
    title: 'Promo / Section Boxes'
    redirect: m2/realty/promoboxes
    redirectClose: m2/realty/promoboxes
form:
    fields:
        box_1_title:
            label: 'Box 1 Title'
            type: text
        box_1_description:
            label: 'Box 1 Description'
            type: textarea
            size: small
        box_2_title:
            label: 'Box 2 Title'
            type: text
        box_2_description:
            label: 'Box 2 Description'
            type: textarea
            size: small
        box_3_title:
            label: 'Box 3 Title'
            type: text
        box_3_description:
            label: 'Box 3 Description'
            type: textarea
            size: small
EOF

cat <<'EOF' > "$PLUGIN_ROOT/controllers/News.php"
<?php namespace M2\Realty\Controllers;

use Backend\Classes\Controller;
use Backend\Facades\BackendMenu;

class News extends Controller
{
    public $implement = [
        \Backend\Behaviors\FormController::class,
        \Backend\Behaviors\ListController::class,
    ];

    public $formConfig = 'config_form.yaml';
    public $listConfig = 'config_list.yaml';

    public function __construct()
    {
        parent::__construct();

        BackendMenu::setContext('M2.Realty', 'realty', 'news');
    }
}
EOF

cat <<'EOF' > "$PLUGIN_ROOT/controllers/news/config_form.yaml"
name: News
modelClass: M2\Realty\Models\News
defaultRedirect: m2/realty/news
form:
    tabs:
        fields:
            title:
                label: Title
                span: left
            slug:
                label: Slug
                span: right
                preset:
                    field: title
                    type: slug
            excerpt:
                label: Excerpt
                type: textarea
                size: small
                span: full
            content:
                label: Content
                type: richeditor
                size: huge
                span: full
            image:
                label: Featured Image
                type: fileupload
                mode: image
                span: left
            is_published:
                label: Published?
                type: switch
                span: right
            published_at:
                label: Publish Date
                type: datepicker
                mode: datetime
                span: right
create:
    title: 'Create News'
    redirect: m2/realty/news/update/:id
    redirectClose: m2/realty/news
update:
    title: 'Edit News'
    redirect: m2/realty/news
    redirectClose: m2/realty/news
EOF

cat <<'EOF' > "$PLUGIN_ROOT/controllers/news/config_list.yaml"
list:
    columns:
        title:
            label: Title
            searchable: true
        is_published:
            label: Published
            type: switch
        published_at:
            label: 'Publish Date'
            type: datetime
        created_at:
            label: Created
            type: datetime
modelClass: M2\Realty\Models\News
title: News
recordUrl: m2/realty/news/update/:id
noRecordsMessage: backend::lang.list.no_records
recordsPerPage: 20
toolbar:
    buttons: list_toolbar
    search:
        prompt: backend::lang.list.search_prompt
EOF

cat <<'EOF' > "$PLUGIN_ROOT/controllers/Videos.php"
<?php namespace M2\Realty\Controllers;

use Backend\Classes\Controller;
use Backend\Facades\BackendMenu;

class Videos extends Controller
{
    public $implement = [
        \Backend\Behaviors\FormController::class,
        \Backend\Behaviors\ListController::class,
    ];

    public $formConfig = 'config_form.yaml';
    public $listConfig = 'config_list.yaml';

    public function __construct()
    {
        parent::__construct();

        BackendMenu::setContext('M2.Realty', 'realty', 'videos');
    }
}
EOF

cat <<'EOF' > "$PLUGIN_ROOT/controllers/videos/config_form.yaml"
name: Videos
modelClass: M2\Realty\Models\Video
defaultRedirect: m2/realty/videos
form:
    fields:
        title:
            label: Title
            span: left
        slug:
            label: Slug
            span: right
            preset:
                field: title
                type: slug
        cover:
            label: Cover Image
            type: fileupload
            mode: image
            span: left
            imageWidth: 800
            imageHeight: 450
        video_file:
            label: Video File
            type: fileupload
            mode: file
            span: right
        video_url:
            label: External Video URL
            type: text
            span: full
        published_at:
            label: Publish At
            type: datepicker
            mode: datetime
            span: left
        is_published:
            label: Published?
            type: switch
            span: right
create:
    title: 'Create Video'
    redirect: m2/realty/videos/update/:id
    redirectClose: m2/realty/videos
update:
    title: 'Edit Video'
    redirect: m2/realty/videos
    redirectClose: m2/realty/videos
EOF

cat <<'EOF' > "$PLUGIN_ROOT/controllers/videos/config_list.yaml"
list:
    columns:
        title:
            label: Title
            searchable: true
            sortable: true
        published_at:
            label: 'Published At'
            type: datetime
            sortable: true
        is_published:
            label: Published
            type: switch
modelClass: M2\Realty\Models\Video
title: Videos
recordUrl: m2/realty/videos/update/:id
noRecordsMessage: backend::lang.list.no_records
recordsPerPage: 20
toolbar:
    buttons: list_toolbar
    search:
        prompt: backend::lang.list.search_prompt
EOF

cat <<'EOF' > "$PLUGIN_ROOT/Plugin.php"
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
                    'promo' => [
                        'label' => 'Promo Boxes',
                        'icon'  => 'icon-th-large',
                        'url'   => \Backend::url('m2/realty/promoboxes')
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
EOF

cat <<'EOF' > "$PLUGIN_ROOT/routes.php"
<?php

use Illuminate\Support\Facades\Route;
use Illuminate\Support\Facades\Response;
use M2\Realty\Models\Hero;
use M2\Realty\Models\News;
use M2\Realty\Models\PromoBoxes;
use M2\Realty\Models\Video;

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
EOF

chmod 644 "$PLUGIN_ROOT"/updates/v1.0.3/create_promo_boxes_table.php
chmod 644 "$PLUGIN_ROOT"/updates/v1.0.4/create_news_table.php
chmod 644 "$PLUGIN_ROOT"/updates/v1.0.5/create_videos_table.php
chmod 644 "$PLUGIN_ROOT/updates/version.yaml"
chmod 644 "$PLUGIN_ROOT"/models/*.php
chmod 644 "$PLUGIN_ROOT"/controllers/*.php
chmod 644 "$PLUGIN_ROOT"/controllers/promoboxes/config_form.yaml
chmod 644 "$PLUGIN_ROOT"/controllers/news/config_form.yaml
chmod 644 "$PLUGIN_ROOT"/controllers/news/config_list.yaml
chmod 644 "$PLUGIN_ROOT"/controllers/videos/config_form.yaml
chmod 644 "$PLUGIN_ROOT"/controllers/videos/config_list.yaml
chmod 644 "$PLUGIN_ROOT/Plugin.php" "$PLUGIN_ROOT/routes.php"

echo "[3/7] Clearing Winter cache..."
php artisan cache:clear

echo "[4/7] Running migrations (php artisan winter:up)..."
set +e
WINTER_OUTPUT=$(php artisan winter:up 2>&1)
WINTER_STATUS=$?
set -e
echo "$WINTER_OUTPUT"
if [[ $WINTER_STATUS -ne 0 ]]; then
    echo "winter:up exited with status $WINTER_STATUS. Resolve the issue and rerun."
    exit $WINTER_STATUS
fi

echo "[5/7] Checking database tables..."
MYSQL_CMD=(mysql -u "$MYSQL_USER")
if [[ -n "$MYSQL_PASS" ]]; then
    MYSQL_CMD+=(-p"$MYSQL_PASS")
fi
MYSQL_CMD+=(-D "$DB_NAME" -e "SHOW TABLES;")
if ! TABLES_OUTPUT=$("${MYSQL_CMD[@]}" 2>&1); then
    echo "MySQL check failed:"
    echo "$TABLES_OUTPUT"
else
    echo "$TABLES_OUTPUT"
    for table in m2_promo_boxes m2_news m2_videos; do
        if grep -q "$table" <<< "$TABLES_OUTPUT"; then
            echo "[OK] Table '$table' exists."
        else
            echo "[WARN] Table '$table' is missing. Run php artisan winter:up again or inspect migrations."
        fi
    done
fi

echo "[6/7] Testing API endpoints with curl..."
if command -v curl >/dev/null 2>&1; then
    for endpoint in promo-boxes news videos; do
        echo "GET http://localhost:8000/api/$endpoint"
        if RESPONSE=$(curl -sS -w "\nHTTP %{http_code}\n" "http://localhost:8000/api/$endpoint"); then
            echo "$RESPONSE"
        else
            echo "[ERROR] curl request failed for /api/$endpoint"
        fi
    done
else
    echo "curl is not installed; skipping HTTP verification."
fi

echo "[7/7] Final checklist:"
echo " - To enter maintenance mode, run: php artisan winter:down (WARNING: blocks visitors until php artisan winter:up; command never deletes data automatically)."
echo " - Create or reset a backend admin user if needed: php artisan winter:passwd"
echo " - Review backend navigation under Content > Videos, News, Promo Boxes."
echo " - Re-run this script after pulling updates to keep files synced."

echo "Setup completed."
