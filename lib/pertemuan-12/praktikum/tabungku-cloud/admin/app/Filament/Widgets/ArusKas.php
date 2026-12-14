<?php

namespace App\Filament\Widgets;

use App\Models\Kegiatan;
use Filament\Widgets\ChartWidget;

class ArusKas extends ChartWidget
{
    protected ?string $heading = 'Arus Kas 14 Hari Terakhir';

    protected static ?int $sort = 2;

    protected int|string|array $columnSpan = 1;

    protected function getData(): array
    {
        $mulai = today()->subDays(13);
        $akhir = today();

        $baris = Kegiatan::query()
            ->whereBetween('tanggal', [$mulai->toDateString(), $akhir->toDateString()])
            ->whereIn('tipe', ['pemasukan', 'pengeluaran'])
            ->selectRaw(
                "DATE(tanggal) as hari,
                 SUM(CASE WHEN tipe = 'pemasukan' THEN nominal ELSE 0 END) as masuk,
                 SUM(CASE WHEN tipe = 'pengeluaran' THEN nominal ELSE 0 END) as keluar",
            )
            ->groupBy('hari')
            ->get()
            ->keyBy('hari');

        $label = [];
        $masuk = [];
        $keluar = [];

        // Hari tanpa data tetap tampil dengan nilai 0.
        for ($i = 13; $i >= 0; $i--) {
            $hari = today()->subDays($i);
            $kunci = $hari->toDateString();
            $label[] = $hari->translatedFormat('d M');
            $masuk[] = (int) ($baris[$kunci]->masuk ?? 0);
            $keluar[] = (int) ($baris[$kunci]->keluar ?? 0);
        }

        return [
            'datasets' => [
                [
                    'label' => 'Pemasukan',
                    'data' => $masuk,
                    'borderColor' => '#10b981',
                    'backgroundColor' => 'rgba(16, 185, 129, 0.15)',
                    'fill' => false,
                    'tension' => 0.3,
                ],
                [
                    'label' => 'Pengeluaran',
                    'data' => $keluar,
                    'borderColor' => '#ef4444',
                    'backgroundColor' => 'rgba(239, 68, 68, 0.15)',
                    'fill' => false,
                    'tension' => 0.3,
                ],
            ],
            'labels' => $label,
        ];
    }

    protected function getType(): string
    {
        return 'line';
    }
}
