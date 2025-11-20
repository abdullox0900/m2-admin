<?php namespace M2\Realty\Updates;

use Schema;
use Winter\Storm\Database\Updates\Migration;

class CreateSubscriptionsTable extends Migration
{
    public function up()
    {
        Schema::create('m2_subscriptions', function ($table) {
            $table->increments('id');
            $table->string('email');
            $table->string('name')->nullable();
            $table->string('ip')->nullable();
            $table->text('meta')->nullable();
            $table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('m2_subscriptions');
    }
}
