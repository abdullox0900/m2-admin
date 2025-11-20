<?php namespace M2\Realty\Updates;

use Schema;
use Winter\Storm\Database\Updates\Migration;

class CreateOfficesTable extends Migration
{
    public function up()
    {
        Schema::create('m2_offices', function ($table) {
            $table->increments('id');
            $table->string('name');
            $table->string('phone')->nullable();
            $table->string('address')->nullable();
            $table->text('working_hours')->nullable();
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('m2_offices');
    }
}
