<?php namespace M2\Realty\Updates;

use Schema;
use Winter\Storm\Database\Updates\Migration;

class RemoveImageColumnFromHeroesTable extends Migration
{
    public function up()
    {
        if (Schema::hasColumn('m2_heroes', 'image')) {
            Schema::table('m2_heroes', function ($table) {
                $table->dropColumn('image');
            });
        }
    }

    public function down()
    {
        if (!Schema::hasColumn('m2_heroes', 'image')) {
            Schema::table('m2_heroes', function ($table) {
                $table->string('image')->nullable();
            });
        }
    }
}
