<?php namespace M2\Realty\Updates;

use Schema;
use Winter\Storm\Database\Updates\Migration;

class CreateSubscribeSectionTable extends Migration
{
    public function up()
    {
        Schema::create('m2_subscribe_section', function ($table) {
            $table->increments('id');
            $table->string('title')->nullable();
            $table->text('description_1')->nullable();
            $table->text('description_2')->nullable();
            $table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('m2_subscribe_section');
    }
}
