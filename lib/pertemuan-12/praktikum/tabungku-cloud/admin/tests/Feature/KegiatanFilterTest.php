<?php

namespace Tests\Feature;

use App\Filament\Resources\Kegiatans\Pages\ManageKegiatans;
use App\Models\Admin;
use App\Models\Kategori;
use App\Models\Kegiatan;
use App\Models\Pengguna;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Livewire\Livewire;
use Tests\TestCase;

class KegiatanFilterTest extends TestCase
{
    use DatabaseTransactions;

    private Admin $admin;

    private Pengguna $ani;

    private Pengguna $budi;

    private Kategori $makan;

    private Kategori $transport;

    protected function setUp(): void
    {
        parent::setUp();

        Filament::setCurrentPanel(Filament::getPanel('admin'));

        // Database uji memakai MySQL yang sama dengan data demo. Kosongkan
        // tabel kegiatan di dalam transaksi agar paginasi tabel hanya
        // berisi record yang dibuat test ini (rollback setelah test).
        Kegiatan::query()->delete();

        $this->admin = Admin::firstOrCreate(
            ['email' => 'admin-uji@tabungku.test'],
            ['name' => 'Administrator Uji', 'password' => 'admin12345'],
        );

        $this->ani = Pengguna::forceCreate([
            'nama' => 'Ani Uji',
            'email' => 'ani-uji@contoh.id',
            'password_hash' => 'x',
            'target_harian' => 20000,
            'aktif' => true,
        ]);

        $this->budi = Pengguna::forceCreate([
            'nama' => 'Budi Uji',
            'email' => 'budi-uji@contoh.id',
            'password_hash' => 'x',
            'target_harian' => 30000,
            'aktif' => true,
        ]);

        $this->makan = Kategori::create([
            'nama' => 'Makan Filter Uji',
            'urutan' => 91,
            'aktif' => true,
        ]);

        $this->transport = Kategori::create([
            'nama' => 'Transport Filter Uji',
            'urutan' => 92,
            'aktif' => true,
        ]);
    }

    public function test_filter_kategori_dan_pengguna(): void
    {
        $makanAni = $this->kegiatan($this->ani, $this->makan, 'Makan Ani', today());
        $transportBudi = $this->kegiatan($this->budi, $this->transport, 'Transport Budi', today());

        Livewire::actingAs($this->admin)
            ->test(ManageKegiatans::class)
            ->loadTable()
            ->assertCanSeeTableRecords([$makanAni, $transportBudi])
            ->filterTable('kategori_id', $this->makan->id)
            ->assertCanSeeTableRecords([$makanAni])
            ->assertCanNotSeeTableRecords([$transportBudi])
            ->resetTableFilters()
            ->filterTable('user_id', $this->budi->id)
            ->assertCanSeeTableRecords([$transportBudi])
            ->assertCanNotSeeTableRecords([$makanAni]);
    }

    public function test_filter_rentang_tanggal_menyaring_kegiatan_lama(): void
    {
        $baru = $this->kegiatan($this->ani, $this->makan, 'Kegiatan baru', today());
        $lama = $this->kegiatan($this->ani, $this->makan, 'Kegiatan lama', today()->subDays(30));

        Livewire::actingAs($this->admin)
            ->test(ManageKegiatans::class)
            ->loadTable()
            ->filterTable('tanggal', [
                'dari' => today()->subDays(2)->toDateString(),
                'sampai' => today()->toDateString(),
            ])
            ->assertCanSeeTableRecords([$baru])
            ->assertCanNotSeeTableRecords([$lama]);
    }

    private function kegiatan(
        Pengguna $pengguna,
        Kategori $kategori,
        string $judul,
        \DateTimeInterface $tanggal,
    ): Kegiatan {
        return Kegiatan::create([
            'user_id' => $pengguna->id,
            'judul' => $judul,
            'tanggal' => $tanggal,
            'selesai' => false,
            'tipe' => 'pengeluaran',
            'nominal' => 10000,
            'kategori_id' => $kategori->id,
        ]);
    }
}
