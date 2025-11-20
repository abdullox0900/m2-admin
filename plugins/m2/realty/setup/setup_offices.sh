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
    "$PLUGIN_ROOT/updates/v1.0.9" \
    "$PLUGIN_ROOT/models" \
    "$PLUGIN_ROOT/controllers/offices" \
    "$PLUGIN_ROOT/setup"

write_file() {
    local path="$1"
    local contents="$2"
    printf "%s" "$contents" > "$path"
    chmod 644 "$path"
    echo "  - wrote $path"
}

echo "[2/7] Writing plugin files..."

write_file "$PLUGIN_ROOT/updates/v1.0.9/create_offices_table.php" "<?php namespace M2\\Realty\\Updates;\n\nuse Schema;\nuse Winter\\Storm\\Database\\Updates\\Migration;\n\nclass CreateOfficesTable extends Migration\n{\n    public function up()\n    {\n        Schema::create('m2_offices', function (\$table) {\n            \$table->increments('id');\n            \$table->string('name');\n            \$table->string('phone')->nullable();\n            \$table->string('address')->nullable();\n            \$table->text('working_hours')->nullable();\n            \$table->decimal('latitude', 10, 7)->nullable();\n            \$table->decimal('longitude', 10, 7)->nullable();\n            \$table->boolean('is_active')->default(true);\n            \$table->timestamps();\n        });\n    }\n\n    public function down()\n    {\n        Schema::dropIfExists('m2_offices');\n    }\n}\n"

write_file "$PLUGIN_ROOT/updates/version.yaml" "$(cat <<'EOF'
$(cat plugins/m2/realty/updates/version.yaml)
EOF
)"

write_file "$PLUGIN_ROOT/models/Office.php" "<?php namespace M2\\Realty\\Models;\n\nuse Model;\nuse Winter\\Storm\\Database\\Builder;\n\nclass Office extends Model\n{\n    protected \$table = 'm2_offices';\n\n    protected \$fillable = [\n        'name',\n        'phone',\n        'address',\n        'working_hours',\n        'latitude',\n        'longitude',\n        'is_active',\n    ];\n\n    public \$attachOne = [\n        'image' => 'System\\Models\\File',\n    ];\n\n    public function scopeActive(Builder \$query)\n    {\n        return \$query\n            ->where('is_active', true)\n            ->orderBy('name');\n    }\n}\n"

write_file "$PLUGIN_ROOT/controllers/Offices.php" "<?php namespace M2\\Realty\\Controllers;\n\nuse Backend\\Classes\\Controller;\nuse Backend\\Facades\\BackendMenu;\n\nclass Offices extends Controller\n{\n    public \$implement = [\n        \\Backend\\Behaviors\\FormController::class,\n        \\Backend\\Behaviors\\ListController::class,\n    ];\n\n    public \$formConfig = 'config_form.yaml';\n    public \$listConfig = 'config_list.yaml';\n\n    public function __construct()\n    {\n        parent::__construct();\n\n        BackendMenu::setContext('M2.Realty', 'realty', 'offices');\n    }\n}\n"

write_file "$PLUGIN_ROOT/controllers/offices/config_form.yaml" "name: Offices\nmodelClass: M2\\Realty\\Models\\Office\ndefaultRedirect: m2/realty/offices\nform:\n    fields:\n        name:\n            label: Name\n            type: text\n            span: full\n        phone:\n            label: Phone\n            type: text\n            span: left\n        address:\n            label: Address\n            type: text\n            span: right\n        working_hours:\n            label: Working hours\n            type: textarea\n            size: large\n            span: full\n        latitude:\n            label: Latitude\n            type: text\n            span: left\n        longitude:\n            label: Longitude\n            type: text\n            span: right\n        image:\n            label: Image\n            type: fileupload\n            mode: image\n            imageWidth: 400\n            imageHeight: 300\n            span: left\n        is_active:\n            label: Active\n            type: checkbox\n            span: right\ncreate:\n    title: 'Create Office'\n    redirect: m2/realty/offices/update/:id\n    redirectClose: m2/realty/offices\nupdate:\n    title: 'Edit Office'\n    redirect: m2/realty/offices\n    redirectClose: m2/realty/offices\n"

write_file "$PLUGIN_ROOT/controllers/offices/config_list.yaml" "list:\n    columns:\n        id:\n            label: ID\n            sortable: true\n        name:\n            label: Name\n            searchable: true\n            sortable: true\n        phone:\n            label: Phone\n        address:\n            label: Address\n        is_active:\n            label: Active\n            type: switch\n        created_at:\n            label: Created\n            type: datetime\n            sortable: true\nmodelClass: M2\\Realty\\Models\\Office\ntitle: Offices\nrecordUrl: m2/realty/offices/update/:id\nnoRecordsMessage: backend::lang.list.no_records\nrecordsPerPage: 20\ntoolbar:\n    buttons: list_toolbar\n    search:\n        prompt: backend::lang.list.search_prompt\n"

write_file "$PLUGIN_ROOT/Plugin.php" "$(cat plugins/m2/realty/Plugin.php)"
write_file "$PLUGIN_ROOT/routes.php" "$(cat plugins/m2/realty/routes.php)"

echo "[3/7] Clearing cache..."
php artisan cache:clear

echo "[4/7] Running migrations..."
WINTER_OUTPUT=$(php artisan winter:up 2>&1 || true)
echo "$WINTER_OUTPUT"

echo "[5/7] Checking database for m2_offices..."
MYSQL_ARGS=(-u "$MYSQL_USER")
if [[ -n "$MYSQL_PASS" ]]; then
    MYSQL_ARGS+=(-p"$MYSQL_PASS")
fi
MYSQL_ARGS+=(-e "USE \`$DB_NAME\`; SHOW TABLES;")
MYSQL_RESULT=$(mysql "${MYSQL_ARGS[@]}" 2>&1 || true)
echo "$MYSQL_RESULT"
if grep -q "m2_offices" <<< "$MYSQL_RESULT"; then
    echo "[OK] m2_offices table found."
else
    echo "[WARN] m2_offices table not found. Re-run php artisan winter:up or inspect migrations."
fi

echo "[6/7] Testing /api/offices..."
if RESPONSE=$(curl -sS -w "\nHTTP %{http_code}\n" http://localhost:8000/api/offices); then
    echo "$RESPONSE"
else
    echo "[WARN] curl failed to reach /api/offices."
fi

echo "[7/7] Final notes:"
echo " - To enter maintenance mode manually, run: php artisan winter:down"
echo "   WARNING: Maintenance mode blocks visitors until you run php artisan winter:up again; command never deletes data automatically."
echo " - Need an admin account? Run: php artisan winter:passwd"
echo " - Review the new Offices menu under Realty in the backend."

echo "Setup completed."
