<?php

namespace Tests\Feature;

use Tests\TestCase;

class ExampleTest extends TestCase
{
    /**
     * Halaman utama diarahkan ke panel admin Filament.
     */
    public function test_halaman_utama_mengarah_ke_admin(): void
    {
        $this->get('/')->assertRedirect('/admin');
    }
}
