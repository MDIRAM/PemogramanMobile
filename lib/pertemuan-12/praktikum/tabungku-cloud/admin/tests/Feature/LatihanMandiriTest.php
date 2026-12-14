<?php

namespace Tests\Feature;

use App\Filament\Resources\Kategoris\Pages\ManageKategoris;
use App\Filament\Resources\Penggunas\Pages\ManagePenggunas;
use App\Models\Admin;
use App\Models\Kategori;
use App\Models\Kegiatan;
use App\Models\Pengguna;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\Validator;
use Livewire\Livewire;
use Tests\TestCase;

/**
 * Latihan mandiri 1–3 pada modul Pertemuan 12:
 * total pengeluaran per pengguna, aksi massal kategori, dan pesan validasi
 * Bahasa Indonesia.
 */
class LatihanMandiriTest extends TestCase
{
    use DatabaseTransactions;

    private Admin $admin;

    protected function setUp(): void
    {
        parent::setUp();

        Filament::setCurrentPanel(Filament::getPanel('admin'));

        Kegiatan::query()->delete();

        $this->admin = Admin::firstOrCreate(
            ['email' => 'admin-uji@tabungku.test'],
            ['name' => 'Administrator Uji', 'password' => 'admin12345'],
        );
    }

    public function test_kolom_total_pengeluaran_tidak_menghitung_pemasukan(): void
    {
        $pengguna = Pengguna::forceCreate([
            'nama' => 'Pengguna Latihan',
            'email' => 'latihan-uji@contoh.id',
            'password_hash' => 'x',
            'target_harian' => 20000,
            'aktif' => true,
        ]);

        $kategori = Kategori::create([
            'nama' => 'Kategori Latihan Uji',
            'urutan' => 95,
            'aktif' => true,
        ]);

        Kegiatan::create([
            'user_id' => $pengguna->id,
            'judul' => 'Pengeluaran latihan',
            'tanggal' => today(),
            'selesai' => false,
            'tipe' => 'pengeluaran',
            'nominal' => 15000,
            'kategori_id' => $kategori->id,
        ]);

        Kegiatan::create([
            'user_id' => $pengguna->id,
            'judul' => 'Pemasukan latihan',
            'tanggal' => today(),
            'selesai' => false,
            'tipe' => 'pemasukan',
            'nominal' => 50000,
        ]);

        // Relasi terbatas hanya menjumlahkan tipe pengeluaran.
        $this->assertSame(15000, (int) $pengguna->pengeluaran()->sum('nominal'));

        Livewire::actingAs($this->admin)
            ->test(ManagePenggunas::class)
            ->loadTable()
            ->assertTableColumnStateSet('pengeluaran_sum_nominal', 15000, $pengguna);
    }

    public function test_aksi_massal_menonaktifkan_banyak_kategori(): void
    {
        $pertama = Kategori::create([
            'nama' => 'Bulk Pertama Uji',
            'urutan' => 96,
            'aktif' => true,
        ]);

        $kedua = Kategori::create([
            'nama' => 'Bulk Kedua Uji',
            'urutan' => 97,
            'aktif' => true,
        ]);

        Livewire::actingAs($this->admin)
            ->test(ManageKategoris::class)
            ->loadTable()
            ->callTableBulkAction('nonaktifkan', [$pertama, $kedua])
            ->assertHasNoActionErrors();

        $this->assertFalse($pertama->fresh()->aktif);
        $this->assertFalse($kedua->fresh()->aktif);
    }

    public function test_pesan_validasi_required_dan_unique_bahasa_indonesia(): void
    {
        app()->setLocale('id');

        Kategori::create([
            'nama' => 'Validasi Uji',
            'urutan' => 98,
            'aktif' => true,
        ]);

        $this->assertSame(
            'nama wajib diisi.',
            Validator::make([], ['nama' => 'required'])->errors()->first('nama'),
        );

        $this->assertSame(
            'nama sudah digunakan.',
            Validator::make(
                ['nama' => 'Validasi Uji'],
                ['nama' => 'unique:kategori,nama'],
            )->errors()->first('nama'),
        );
    }
}
