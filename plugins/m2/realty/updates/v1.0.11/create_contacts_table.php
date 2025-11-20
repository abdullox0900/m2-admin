<?php namespace M2\Realty\Updates;

use Schema;
use Winter\Storm\Database\Updates\Migration;

class CreateContactsTable extends Migration
{
    public function up()
    {
        Schema::create('m2_contacts', function ($table) {
            $table->increments('id');
            $table->string('phone');
            $table->text('address')->nullable();
            $table->text('socials')->nullable();
            $table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('m2_contacts');
    }
}
