<?php

namespace App\Filament\Widgets;

use App\Models\Kegiatan;
use App\Models\Pengguna;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

class StatistikHariIni extends StatsOverviewWidget
{
    protected static ?int $sort = 0;

    protected int|string|array $columnSpan = 'full';

    protected function getStats(): array
    {
        $hariIni = today();

        $penggunaAktif = Pengguna::where('aktif', true)->count();
        $pendaftarHariIni = Pengguna::whereDate('created_at', $hariIni)->count();

        $kegiatanHariIni = Kegiatan::whereDate('tanggal', $hariIni)->count();
        $selesaiHariIni = Kegiatan::whereDate('tanggal', $hariIni)
            ->where('selesai', true)
            ->count();

        // Sparkline 7 hari: jumlah kegiatan per hari, hari ini paling kanan.
        $sparkline = collect(range(6, 0))
            ->map(fn (int $mundur): int => Kegiatan::whereDate(
                'tanggal',
                $hariIni->copy()->subDays($mundur),
            )->count())
            ->all();

        $pemasukan = (int) Kegiatan::whereDate('tanggal', $hariIni)
            ->where('tipe', 'pemasukan')
            ->sum('nominal');

        $pengeluaran = (int) Kegiatan::whereDate('tanggal', $hariIni)
            ->where('tipe', 'pengeluaran')
            ->sum('nominal');

        return [
            Stat::make('Pengguna aktif', number_format($penggunaAktif, 0, ',', '.'))
                ->description($pendaftarHariIni.' pendaftar hari ini')
                ->descriptionIcon('heroicon-m-user-plus')
                ->color('primary'),
            Stat::make('Kegiatan hari ini', number_format($kegiatanHariIni, 0, ',', '.'))
                ->description($selesaiHariIni.' selesai')
                ->descriptionIcon('heroicon-m-check-circle')
                ->chart($sparkline)
                ->chartColor('info')
                ->color('info'),
            Stat::make('Pemasukan hari ini', self::rupiah($pemasukan))
                ->description('Semua pengguna')
                ->descriptionIcon('heroicon-m-arrow-trending-up')
                ->color('success'),
            Stat::make('Pengeluaran hari ini', self::rupiah($pengeluaran))
                ->description('Semua pengguna')
                ->descriptionIcon('heroicon-m-arrow-trending-down')
                ->color('danger'),
        ];
    }

    private static function rupiah(int $nominal): string
    {
        return 'Rp '.number_format($nominal, 0, ',', '.');
    }
}
