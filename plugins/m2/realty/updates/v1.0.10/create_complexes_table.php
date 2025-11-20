<?php namespace M2\Realty\Updates;

use Schema;
use Winter\Storm\Database\Updates\Migration;

class CreateComplexesTable extends Migration
{
    public function up()
    {
        Schema::create('m2_complexes', function ($table) {
            $table->increments('id');
            $table->string('title');
            $table->string('slug')->nullable()->unique();
            $table->string('price')->nullable();
            $table->string('price_label')->nullable();
            $table->string('location')->nullable();
            $table->text('tags')->nullable();
            $table->boolean('is_published')->default(false);
            $table->timestamp('published_at')->nullable();
            $table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('m2_complexes');
    }
}
