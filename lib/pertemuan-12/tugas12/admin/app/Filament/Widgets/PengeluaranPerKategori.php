<?php

namespace App\Filament\Widgets;

use App\Models\Kegiatan;
use Filament\Widgets\ChartWidget;

class PengeluaranPerKategori extends ChartWidget
{
    protected ?string $heading = 'Pengeluaran per Kategori';

    protected static ?int $sort = 1;

    protected int|string|array $columnSpan = 1;

    public ?string $filter = '30';

    private const WARNA = [
        '#0d9488',
        '#f59e0b',
        '#3b82f6',
        '#ef4444',
        '#8b5cf6',
        '#10b981',
        '#ec4899',
        '#64748b',
    ];

    protected function getFilters(): ?array
    {
        return [
            '7' => '7 hari terakhir',
            '30' => '30 hari terakhir',
            '365' => '1 tahun terakhir',
        ];
    }

    protected function getData(): array
    {
        $jumlahHari = (int) ($this->filter ?: 30);
        $mulai = today()->subDays($jumlahHari - 1);

        $baris = Kegiatan::query()
            ->join('kategori', 'kategori.id', '=', 'kegiatan.kategori_id')
            ->where('kegiatan.tipe', 'pengeluaran')
            ->whereDate('kegiatan.tanggal', '>=', $mulai)
            ->selectRaw('kategori.nama as nama, SUM(kegiatan.nominal) as total')
            ->groupBy('kategori.nama')
            ->orderByDesc('total')
            ->get();

        return [
            'datasets' => [
                [
                    'label' => 'Pengeluaran',
                    'data' => $baris->pluck('total')->map(fn ($total): int => (int) $total)->all(),
                    'backgroundColor' => array_slice(self::WARNA, 0, max($baris->count(), 1)),
                    'borderColor' => '#ffffff',
                    'borderWidth' => 2,
                ],
            ],
            'labels' => $baris->pluck('nama')->all(),
        ];
    }

    protected function getType(): string
    {
        return 'doughnut';
    }
}
