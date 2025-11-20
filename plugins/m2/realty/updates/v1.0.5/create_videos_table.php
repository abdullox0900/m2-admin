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
