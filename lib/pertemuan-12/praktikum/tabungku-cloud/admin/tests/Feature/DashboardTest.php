<?php

namespace Tests\Feature;

use App\Filament\Widgets\ArusKas;
use App\Filament\Widgets\PengeluaranPerKategori;
use App\Filament\Widgets\StatistikHariIni;
use App\Models\Admin;
use App\Models\Kategori;
use App\Models\Kegiatan;
use App\Models\Pengguna;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Livewire\Livewire;
use Tests\TestCase;

class DashboardTest extends TestCase
{
    use DatabaseTransactions;

    protected function setUp(): void
    {
        parent::setUp();

        Filament::setCurrentPanel(Filament::getPanel('admin'));

        // Database uji memakai MySQL yang sama dengan data demo. Kosongkan
        // tabel kegiatan di dalam transaksi agar paginasi tabel hanya
        // berisi record yang dibuat test ini (rollback setelah test).
        Kegiatan::query()->delete();
    }

    public function test_halaman_login_dan_dashboard_dapat_dibuka(): void
    {
        $admin = Admin::firstOrCreate(
            ['email' => 'admin-uji@tabungku.test'],
            ['name' => 'Administrator Uji', 'password' => 'admin12345'],
        );

        $this->get('/')->assertRedirect('/admin');
        $this->get('/admin/login')->assertOk();
        $this->actingAs($admin)->get('/admin')->assertOk();
    }

    public function test_widget_statistik_dan_dua_grafik_dirender(): void
    {
        $this->buatDataContoh();

        Livewire::test(StatistikHariIni::class)
            ->assertOk()
            ->assertSee('Pengguna aktif')
            ->assertSee('Kegiatan hari ini');

        Livewire::test(PengeluaranPerKategori::class)
            ->assertOk()
            ->assertSee('30 hari terakhir')
            ->set('filter', '7')
            ->assertOk();

        Livewire::test(ArusKas::class)
            ->assertOk()
            ->assertSee('Arus Kas 14 Hari Terakhir');
    }

    private function buatDataContoh(): void
    {
        $pengguna = Pengguna::forceCreate([
            'nama' => 'Pengguna Uji',
            'email' => 'pengguna-uji@contoh.id',
            'password_hash' => 'x',
            'target_harian' => 20000,
            'aktif' => true,
        ]);

        $makan = Kategori::create(['nama' => 'Makan Uji', 'urutan' => 90, 'aktif' => true]);

        Kegiatan::create([
            'user_id' => $pengguna->id,
            'judul' => 'Makan uji',
            'tanggal' => today(),
            'selesai' => true,
            'tipe' => 'pengeluaran',
            'nominal' => 15000,
            'kategori_id' => $makan->id,
        ]);

        Kegiatan::create([
            'user_id' => $pengguna->id,
            'judul' => 'Uang saku uji',
            'tanggal' => today(),
            'selesai' => true,
            'tipe' => 'pemasukan',
            'nominal' => 50000,
        ]);
    }
}
