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
    "$PLUGIN_ROOT/updates/v1.0.11" \
    "$PLUGIN_ROOT/models" \
    "$PLUGIN_ROOT/controllers/contact" \
    "$PLUGIN_ROOT/setup"

write_file() {
    local path="$1"
    local contents="$2"
    printf "%s" "$contents" > "$path"
    chmod 644 "$path"
    echo "[file] $path"
}

write_file "$PLUGIN_ROOT/updates/v1.0.11/create_contacts_table.php" "<?php namespace M2\\Realty\\Updates;\n\nuse Schema;\nuse Winter\\Storm\\Database\\Updates\\Migration;\n\nclass CreateContactsTable extends Migration\n{\n    public function up()\n    {\n        Schema::create('m2_contacts', function (\$table) {\n            \$table->increments('id');\n            \$table->string('phone');\n            \$table->text('address')->nullable();\n            \$table->text('socials')->nullable();\n            \$table->timestamps();\n        });\n    }\n\n    public function down()\n    {\n        Schema::dropIfExists('m2_contacts');\n    }\n}\n"

write_file "$PLUGIN_ROOT/models/Contact.php" "<?php namespace M2\\Realty\\Models;\n\nuse Model;\n\nclass Contact extends Model\n{\n    protected \$table = 'm2_contacts';\n\n    protected \$fillable = [\n        'phone',\n        'address',\n        'socials',\n    ];\n\n    public function getSocialsAttribute(\$value)\n    {\n        return \$value ? json_decode(\$value, true) : [];\n    }\n\n    public function setSocialsAttribute(\$value)\n    {\n        if (is_array(\$value)) {\n            \$value = json_encode(\$value);\n        }\n\n        \$this->attributes['socials'] = \$value;\n    }\n}\n"

write_file "$PLUGIN_ROOT/controllers/Contact.php" "<?php namespace M2\\Realty\\Controllers;\n\nuse Backend\\Classes\\Controller;\nuse Backend\\Facades\\Backend;\nuse Backend\\Facades\\BackendMenu;\nuse Illuminate\\Support\\Facades\\Redirect;\nuse M2\\Realty\\Models\\Contact as ContactModel;\n\nclass Contact extends Controller\n{\n    public \$implement = [\n        \\Backend\\Behaviors\\FormController::class,\n    ];\n\n    public \$formConfig = 'config_form.yaml';\n\n    public function __construct()\n    {\n        parent::__construct();\n\n        BackendMenu::setContext('M2.Realty', 'realty', 'promo');\n    }\n\n    public function index()\n    {\n        \$record = ContactModel::first() ?: ContactModel::create(['phone' => '']);\n\n        return Redirect::to(Backend::url('m2/realty/contact/update/' . \$record->id));\n    }\n}\n"

write_file "$PLUGIN_ROOT/controllers/contact/config_form.yaml" "modelClass: M2\\Realty\\Models\\Contact\nname: Contact\ncreate: false\nform:\n    fields:\n        phone:\n            label: Phone\n            type: text\n            span: left\n        address:\n            label: Address\n            type: textarea\n            size: large\n            span: right\n        socials:\n            label: Socials\n            type: repeater\n            prompt: Add social link\n            form:\n                fields:\n                    icon:\n                        label: Icon\n                        type: text\n                    url:\n                        label: URL\n                        type: text\n"

write_file "$PLUGIN_ROOT/routes.php" "$(cat plugins/m2/realty/routes.php)"

echo "[cache] Clearing cache..."
php artisan cache:clear

echo "[migrate] Running migrations..."
WINTER_OUTPUT=$(php artisan winter:up 2>&1 || true)
echo "$WINTER_OUTPUT"

echo "[mysql] Checking m2_contacts table..."
MYSQL_ARGS=(-u "$MYSQL_USER")
if [[ -n "$MYSQL_PASS" ]]; then
    MYSQL_ARGS+=(-p"$MYSQL_PASS")
fi
MYSQL_ARGS+=(-e "USE \`$DB_NAME\`; SHOW TABLES;")
MYSQL_RESULT=$(mysql "${MYSQL_ARGS[@]}" 2>&1 || true)
echo "$MYSQL_RESULT"
if grep -q "m2_contacts" <<< "$MYSQL_RESULT"; then
    echo "[OK] m2_contacts table found."
else
    echo "[WARN] m2_contacts table missing. Re-run php artisan winter:up."
fi

echo "[curl] Testing /api/contact..."
if RESPONSE=$(curl -sS -w "\nHTTP %{http_code}\n" http://localhost:8000/api/contact); then
    echo "$RESPONSE"
else
    echo "[WARN] curl failed to reach /api/contact."
fi

echo "Manual maintenance mode: run 'php artisan winter:down' (WARNING: blocks visitors until 'php artisan winter:up'; command never deletes data automatically)."
echo "Setup completed."
