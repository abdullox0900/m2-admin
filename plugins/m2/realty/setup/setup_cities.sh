#!/usr/bin/env bash
set -euo pipefail

MYSQL_USER=${MYSQL_USER:-root}
MYSQL_PASS=${MYSQL_PASS:-}
DB_NAME=${DB_NAME:-m2}

require_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "[ERROR] Required command '$1' not found. Install it and rerun." >&2
        exit 1
    fi
}

require_cmd php
require_cmd mysql
require_cmd curl

PLUGIN_ROOT="plugins/m2/realty"

echo "[1/7] Ensuring directories exist..."
mkdir -p \
    "$PLUGIN_ROOT/updates/v1.0.8" \
    "$PLUGIN_ROOT/models" \
    "$PLUGIN_ROOT/controllers/cities" \
    "$PLUGIN_ROOT/setup"

write_file() {
    local path="$1"
    local contents="$2"
    printf "%s" "$contents" > "$path"
    chmod 644 "$path"
    echo "  - wrote $path"
}

echo "[2/7] Writing plugin files..."

write_file "$PLUGIN_ROOT/updates/v1.0.8/create_cities_table.php" "<?php namespace M2\\Realty\\Updates;\n\nuse Schema;\nuse Winter\\Storm\\Database\\Updates\\Migration;\n\nclass CreateCitiesTable extends Migration\n{\n    public function up()\n    {\n        Schema::create('m2_cities', function (\$table) {\n            \$table->increments('id');\n            \$table->string('name');\n            \$table->string('slug')->nullable()->unique();\n            \$table->boolean('is_active')->default(true);\n            \$table->integer('sort_order')->default(0);\n            \$table->timestamps();\n        });\n    }\n\n    public function down()\n    {\n        Schema::dropIfExists('m2_cities');\n    }\n}\n"

write_file "$PLUGIN_ROOT/updates/version.yaml" "1.0.0: First version of realty\n1.0.1:\n    - Create Heroes Table\n    - create_heroes_table.php\n1.0.2:\n    - Create Hero Boxes Table\n    - remove_image_column_from_heroes_table.php\n1.0.3:\n    - Create Promo Boxes Table\n    - v1.0.3/create_promo_boxes_table.php\n1.0.4:\n    - Create News Table\n    - v1.0.4/create_news_table.php\n1.0.5:\n    - Create Videos Table\n    - v1.0.5/create_videos_table.php\n1.0.6:\n    - Create Subscribe Section Table\n    - v1.0.6/create_subscribe_section_table.php\n1.0.7:\n    - Create Subscriptions Table\n    - v1.0.7/create_subscriptions_table.php\n1.0.8:\n    - Create Cities Table\n    - v1.0.8/create_cities_table.php\n"

write_file "$PLUGIN_ROOT/models/City.php" "<?php namespace M2\\Realty\\Models;\n\nuse Model;\nuse Winter\\Storm\\Database\\Builder;\n\nclass City extends Model\n{\n    protected \$table = 'm2_cities';\n\n    protected \$fillable = [\n        'name',\n        'slug',\n        'is_active',\n        'sort_order',\n    ];\n\n    public function scopeActive(Builder \$query)\n    {\n        return \$query\n            ->where('is_active', true)\n            ->orderBy('sort_order')\n            ->orderBy('name');\n    }\n}\n"

write_file "$PLUGIN_ROOT/controllers/Cities.php" "<?php namespace M2\\Realty\\Controllers;\n\nuse Backend\\Classes\\Controller;\nuse Backend\\Facades\\BackendMenu;\n\nclass Cities extends Controller\n{\n    public \$implement = [\n        \\Backend\\Behaviors\\FormController::class,\n        \\Backend\\Behaviors\\ListController::class,\n    ];\n\n    public \$formConfig = 'config_form.yaml';\n    public \$listConfig = 'config_list.yaml';\n\n    public function __construct()\n    {\n        parent::__construct();\n\n        BackendMenu::setContext('M2.Realty', 'realty', 'cities');\n    }\n}\n"

write_file "$PLUGIN_ROOT/controllers/cities/config_form.yaml" "name: Cities\nmodelClass: M2\\Realty\\Models\\City\ndefaultRedirect: m2/realty/cities\nform:\n    fields:\n        name:\n            label: Name\n            type: text\n            span: left\n        slug:\n            label: Slug\n            type: text\n            span: right\n            comment: 'Optional. Leave blank to generate automatically.'\n        is_active:\n            label: Active\n            type: checkbox\n            span: left\n        sort_order:\n            label: Sort Order\n            type: number\n            span: right\ncreate:\n    title: 'Create City'\n    redirect: m2/realty/cities/update/:id\n    redirectClose: m2/realty/cities\nupdate:\n    title: 'Edit City'\n    redirect: m2/realty/cities\n    redirectClose: m2/realty/cities\n"

write_file "$PLUGIN_ROOT/controllers/cities/config_list.yaml" "list:\n    columns:\n        id:\n            label: ID\n            sortable: true\n        name:\n            label: Name\n            searchable: true\n            sortable: true\n        is_active:\n            label: Active\n            type: switch\n        sort_order:\n            label: Sort Order\n            sortable: true\n        created_at:\n            label: Created\n            type: datetime\n            sortable: true\nmodelClass: M2\\Realty\\Models\\City\ntitle: Cities\nrecordUrl: m2/realty/cities/update/:id\nnoRecordsMessage: backend::lang.list.no_records\nrecordsPerPage: 20\ntoolbar:\n    buttons: list_toolbar\n    search:\n        prompt: backend::lang.list.search_prompt\n"

write_file "$PLUGIN_ROOT/Plugin.php" "<?php namespace M2\\Realty;\n\nuse System\\Classes\\PluginBase;\n\nclass Plugin extends PluginBase\n{\n    public function pluginDetails()\n    {\n        return [\n            'name' => 'M2 Realty',\n            'description' => 'Управление контентом для сайта M2',\n            'author' => 'M2',\n            'icon' => 'icon-building'\n        ];\n    }\n\n    public function registerNavigation()\n    {\n        return [\n            'realty' => [\n                'label' => 'Недвижимость',\n                'url'   => \\Backend::url('m2/realty/videos'),\n                'icon'  => 'icon-building',\n                'sideMenu' => [\n                    'videos' => [\n                        'label' => 'Videos',\n                        'icon'  => 'icon-video-camera',\n                        'url'   => \\Backend::url('m2/realty/videos')\n                    ],\n                    'news' => [\n                        'label' => 'News',\n                        'icon'  => 'icon-newspaper-o',\n                        'url'   => \\Backend::url('m2/realty/news')\n                    ],\n                    'cities' => [\n                        'label' => 'Cities',\n                        'icon'  => 'icon-globe',\n                        'url'   => \\Backend::url('m2/realty/cities')\n                    ],\n                    'promo' => [\n                        'label' => 'Promo Boxes',\n                        'icon'  => 'icon-th-large',\n                        'url'   => \\Backend::url('m2/realty/promoboxes')\n                    ],\n                    'subscribe' => [\n                        'label' => 'Subscribe Section',\n                        'icon'  => 'icon-envelope',\n                        'url'   => \\Backend::url('m2/realty/subscribesection')\n                    ],\n                    'subscriptions' => [\n                        'label' => 'Subscriptions',\n                        'icon'  => 'icon-users',\n                        'url'   => \\Backend::url('m2/realty/subscriptions')\n                    ],\n                    'hero' => [\n                        'label' => 'Hero Section',\n                        'icon'  => 'icon-image',\n                        'url'   => \\Backend::url('m2/realty/hero')\n                    ],\n                ]\n            ]\n        ];\n    }\n}\n"

write_file "$PLUGIN_ROOT/routes.php" "<?php\n\nuse Illuminate\\Support\\Facades\\Route;\nuse Illuminate\\Support\\Facades\\Response;\nuse Illuminate\\Support\\Facades\\Validator;\nuse M2\\Realty\\Models\\Hero;\nuse M2\\Realty\\Models\\News;\nuse M2\\Realty\\Models\\PromoBoxes;\nuse M2\\Realty\\Models\\Video;\nuse M2\\Realty\\Models\\SubscribeSection;\nuse M2\\Realty\\Models\\Subscription;\nuse M2\\Realty\\Models\\City;\n\n// If frontend uses different origin, enable CORS.\n// README: Expose simple JSON endpoints; configure CORS headers if these routes are consumed by a cross-origin frontend.\n\nRoute::get('api/hero', function () {\n    \\$hero = Hero::with('image')->first();\n\n    if (!\\$hero) {\n        return Response::json(['message' => 'Hero not found'], 404);\n    }\n\n    \\$image = \\$hero->image;\n\n    return Response::json([\n        'id' => \\$hero->id,\n        'image' => \\$image ? url(\\$image->getPath()) : null,\n        'image_thumb' => \\$image ? url(\\$image->getThumb(800, 400, ['mode' => 'crop'])) : null,\n        'created_at' => \\$hero->created_at,\n        'updated_at' => \\$hero->updated_at,\n    ], 200, [], JSON_UNESCAPED_SLASHES);\n});\n\nRoute::get('api/promo-boxes', function () {\n    \\$promo = PromoBoxes::first();\n\n    \\$format = function (\\$title = null, \\$description = null) {\n        return [\n            'title' => \\$title,\n            'description' => \\$description,\n        ];\n    };\n\n    if (!\\$promo) {\n        return Response::json([\n            'box_1' => \\$format(),\n            'box_2' => \\$format(),\n            'box_3' => \\$format(),\n        ], 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);\n    }\n\n    return Response::json([\n        'box_1' => \\$format(\\$promo->box_1_title, \\$promo->box_1_description),\n        'box_2' => \\$format(\\$promo->box_2_title, \\$promo->box_2_description),\n        'box_3' => \\$format(\\$promo->box_3_title, \\$promo->box_3_description),\n    ], 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);\n});\n\nRoute::get('api/news', function () {\n    \\$newsItems = News::published()\n        ->orderBy('published_at', 'desc')\n        ->get()\n        ->map(function (News \\$news) {\n            \\$image = \\$news->image;\n\n            return [\n                'id' => \\$news->id,\n                'title' => \\$news->title,\n                'slug' => \\$news->slug,\n                'excerpt' => \\$news->excerpt,\n                'content' => \\$news->content,\n                'image' => \\$image ? url(\\$image->getPath()) : null,\n                'published_at' => optional(\\$news->published_at)->toIso8601String(),\n                'created_at' => optional(\\$news->created_at)->toIso8601String(),\n                'updated_at' => optional(\\$news->updated_at)->toIso8601String(),\n            ];\n        });\n\n    return Response::json(\\$newsItems, 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);\n});\n\nRoute::get('api/videos', function () {\n    \\$videos = Video::published()\n        ->orderBy('published_at', 'desc')\n        ->get()\n        ->map(function (Video \\$video) {\n            \\$cover = \\$video->cover;\n            \\$videoFile = \\$video->video_file;\n\n            return [\n                'id' => \\$video->id,\n                'title' => \\$video->title,\n                'cover' => \\$cover ? url(\\$cover->getPath()) : null,\n                'video' => \\$video->video_url ?: (\\$videoFile ? url(\\$videoFile->getPath()) : null),\n                'published_at' => optional(\\$video->published_at)->toIso8601String(),\n                'created_at' => optional(\\$video->created_at)->toIso8601String(),\n            ];\n        });\n\n    return Response::json(\\$videos, 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);\n});\n\nRoute::get('api/subscribe-section', function () {\n    \\$section = SubscribeSection::first();\n\n    \\$payload = [\n        'title' => null,\n        'description_1' => null,\n        'description_2' => null,\n    ];\n\n    if (\\$section) {\n        \\$payload['title'] = \\$section->title;\n        \\$payload['description_1'] = \\$section->description_1;\n        \\$payload['description_2'] = \\$section->description_2;\n    }\n\n    return Response::json(\\$payload, 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);\n});\n\nRoute::get('api/cities', function () {\n    \\$cities = City::active()->get(['id', 'name', 'slug']);\n\n    return Response::json(\\$cities, 200, [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);\n});\n\nRoute::post('api/subscribe', function () {\n    \\$validator = Validator::make(request()->all(), [\n        'email' => 'required|email',\n    ]);\n\n    if (\\$validator->fails()) {\n        return Response::json([\n            'success' => false,\n            'errors' => \\$validator->errors(),\n        ], 422);\n    }\n\n    \\$subscription = Subscription::create([\n        'email' => request('email'),\n    ]);\n\n    return Response::json([\n        'success' => true,\n        'id' => \\$subscription->id,\n    ], 201);\n});\n"

chmod 644 "$PLUGIN_ROOT/routes.php"

echo "[3/7] Clearing cache..."
php artisan cache:clear

echo "[4/7] Running migrations..."
WINTER_OUTPUT=$(php artisan winter:up 2>&1 || true)
echo "$WINTER_OUTPUT"

echo "[5/7] Checking database for m2_cities..."
MYSQL_ARGS=(-u "$MYSQL_USER")
if [[ -n "$MYSQL_PASS" ]]; then
    MYSQL_ARGS+=(-p"$MYSQL_PASS")
fi
MYSQL_ARGS+=(-e "USE \`$DB_NAME\`; SHOW TABLES;")
MYSQL_RESULT=$(mysql "${MYSQL_ARGS[@]}" 2>&1 || true)
echo "$MYSQL_RESULT"
if grep -q "m2_cities" <<< "$MYSQL_RESULT"; then
    echo "[OK] m2_cities table found."
else
    echo "[WARN] m2_cities table not found. Re-run php artisan winter:up or inspect migrations."
fi

echo "[6/7] Testing GET /api/cities..."
if RESPONSE=$(curl -sS -w "\nHTTP %{http_code}\n" http://localhost:8000/api/cities); then
    echo "$RESPONSE"
else
    echo "[WARN] curl failed to reach /api/cities."
fi

echo "[7/7] Final notes:"
echo " - To enter maintenance mode manually, run: php artisan winter:down"
echo "   WARNING: Maintenance mode blocks visitors until you run php artisan winter:up again; command does not delete data."
echo " - Need an admin user? Run: php artisan winter:passwd"
echo " - Review the new Cities menu under Realty in the backend."

echo "Setup completed."
