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

mkdir -p \
    "$PLUGIN_ROOT/updates/v1.0.10" \
    "$PLUGIN_ROOT/models" \
    "$PLUGIN_ROOT/controllers/complexes" \
    "$PLUGIN_ROOT/setup"

write_file() {
    local path="$1"
    local contents="$2"
    printf "%s" "$contents" > "$path"
    chmod 644 "$path"
    echo "[file] $path"
}

write_file "$PLUGIN_ROOT/updates/v1.0.10/create_complexes_table.php" "<?php namespace M2\\Realty\\Updates;\n\nuse Schema;\nuse Winter\\Storm\\Database\\Updates\\Migration;\n\nclass CreateComplexesTable extends Migration\n{\n    public function up()\n    {\n        Schema::create('m2_complexes', function (\$table) {\n            \$table->increments('id');\n            \$table->string('title');\n            \$table->string('slug')->nullable()->unique();\n            \$table->string('price')->nullable();\n            \$table->string('price_label')->nullable();\n            \$table->string('location')->nullable();\n            \$table->text('tags')->nullable();\n            \$table->boolean('is_published')->default(false);\n            \$table->timestamp('published_at')->nullable();\n            \$table->timestamps();\n        });\n    }\n\n    public function down()\n    {\n        Schema::dropIfExists('m2_complexes');\n    }\n}\n"

write_file "$PLUGIN_ROOT/models/Complex.php" "<?php namespace M2\\Realty\\Models;\n\nuse Model;\nuse Winter\\Storm\\Database\\Builder;\n\nclass Complex extends Model\n{\n    protected \$table = 'm2_complexes';\n\n    protected \$fillable = [\n        'title',\n        'slug',\n        'price',\n        'price_label',\n        'location',\n        'tags',\n        'is_published',\n        'published_at',\n    ];\n\n    protected \$casts = [\n        'is_published' => 'boolean',\n    ];\n\n    protected \$dates = ['published_at'];\n\n    public \$attachOne = [\n        'image' => 'System\\Models\\File',\n    ];\n\n    public function getTagsAttribute(\$value)\n    {\n        return \$value ? json_decode(\$value, true) : [];\n    }\n\n    public function setTagsAttribute(\$value)\n    {\n        \$this->attributes['tags'] = \$value ? json_encode(\$value) : null;\n    }\n\n    public function scopePublished(Builder \$query)\n    {\n        return \$query\n            ->where('is_published', true)\n            ->whereNotNull('published_at')\n            ->orderByDesc('published_at');\n    }\n}\n"

write_file "$PLUGIN_ROOT/controllers/Complexes.php" "<?php namespace M2\\Realty\\Controllers;\n\nuse Backend\\Classes\\Controller;\nuse Backend\\Facades\\BackendMenu;\n\nclass Complexes extends Controller\n{\n    public \$implement = [\n        \\Backend\\Behaviors\\FormController::class,\n        \\Backend\\Behaviors\\ListController::class,\n    ];\n\n    public \$formConfig = 'config_form.yaml';\n    public \$listConfig = 'config_list.yaml';\n\n    public function __construct()\n    {\n        parent::__construct();\n\n        BackendMenu::setContext('M2.Realty', 'realty', 'complexes');\n    }\n}\n"

write_file "$PLUGIN_ROOT/controllers/complexes/config_form.yaml" "name: Complexes\nmodelClass: M2\\Realty\\Models\\Complex\ndefaultRedirect: m2/realty/complexes\nform:\n    fields:\n        title:\n            label: Title\n            type: text\n            span: left\n        slug:\n            label: Slug\n            type: text\n            span: right\n            preset:\n                field: title\n                type: slug\n        price:\n            label: Price\n            type: text\n            span: left\n        price_label:\n            label: Price Label\n            type: text\n            span: right\n        image:\n            label: Image\n            type: fileupload\n            mode: image\n            span: left\n        location:\n            label: Location\n            type: text\n            span: right\n        tags:\n            label: Tags\n            type: textarea\n            size: small\n            span: full\n        is_published:\n            label: Published\n            type: checkbox\n            span: left\n        published_at:\n            label: Publish Date\n            type: datetimepicker\n            mode: datetime\n            span: right\ncreate:\n    title: 'Create Complex'\n    redirect: m2/realty/complexes/update/:id\n    redirectClose: m2/realty/complexes\nupdate:\n    title: 'Edit Complex'\n    redirect: m2/realty/complexes\n    redirectClose: m2/realty/complexes\n"

write_file "$PLUGIN_ROOT/controllers/complexes/config_list.yaml" "list:\n    columns:\n        title:\n            label: Title\n            searchable: true\n            sortable: true\n        price:\n            label: Price\n            sortable: true\n        published_at:\n            label: Published At\n            type: datetime\n            sortable: true\n        is_published:\n            label: Published\n            type: switch\n            sortable: true\nmodelClass: M2\\Realty\\Models\\Complex\ntitle: Complexes\nrecordUrl: m2/realty/complexes/update/:id\nnoRecordsMessage: backend::lang.list.no_records\nrecordsPerPage: 20\ntoolbar:\n    buttons: list_toolbar\n    search:\n        prompt: backend::lang.list.search_prompt\n"

write_file "$PLUGIN_ROOT/Plugin.php" "$(cat plugins/m2/realty/Plugin.php)"
write_file "$PLUGIN_ROOT/routes.php" "$(cat plugins/m2/realty/routes.php)"

echo "[3/6] Clearing cache..."
php artisan cache:clear

echo "[4/6] Running migrations..."
WINTER_OUTPUT=$(php artisan winter:up 2>&1 || true)
echo "$WINTER_OUTPUT"

echo "[5/6] Checking m2_complexes table..."
MYSQL_ARGS=(-u "$MYSQL_USER")
if [[ -n "$MYSQL_PASS" ]]; then
    MYSQL_ARGS+=(-p"$MYSQL_PASS")
fi
MYSQL_ARGS+=(-e "USE \`$DB_NAME\`; SHOW TABLES;")
MYSQL_RESULT=$(mysql "${MYSQL_ARGS[@]}" 2>&1 || true)
echo "$MYSQL_RESULT"
if grep -q "m2_complexes" <<< "$MYSQL_RESULT"; then
    echo "[OK] m2_complexes table found."
else
    echo "[WARN] m2_complexes table missing. Re-run php artisan winter:up."
fi

echo "[6/6] Hitting /api/complexes..."
if RESPONSE=$(curl -sS -w "\nHTTP %{http_code}\n" http://localhost:8000/api/complexes); then
    echo "$RESPONSE"
else
    echo "[WARN] curl cannot reach /api/complexes."
fi

echo "Manual maintenance mode: run 'php artisan winter:down' (WARNING: blocks visitors until 'php artisan winter:up'; never deletes data automatically)."
echo "Setup completed."
