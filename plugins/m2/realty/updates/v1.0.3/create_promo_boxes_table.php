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
