<?php namespace M2\Realty\Updates;

use Schema;
use Winter\Storm\Database\Updates\Migration;

class CreateHeroesTable extends Migration
{
    public function up()
    {
        Schema::create('m2_heroes', function ($table) {
            $table->increments('id');
            $table->string('image')->nullable();
            $table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('m2_heroes');
    }
}