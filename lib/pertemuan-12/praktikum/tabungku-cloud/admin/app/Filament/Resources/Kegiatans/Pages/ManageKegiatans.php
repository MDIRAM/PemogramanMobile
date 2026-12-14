<?php

namespace App\Filament\Resources\Kegiatans\Pages;

use App\Filament\Resources\Kegiatans\KegiatanResource;
use Filament\Resources\Pages\ManageRecords;

class ManageKegiatans extends ManageRecords
{
    protected static string $resource = KegiatanResource::class;

    // Tanpa CreateAction: kegiatan hanya dibuat dari aplikasi mobile.
    protected function getHeaderActions(): array
    {
        return [];
    }
}
