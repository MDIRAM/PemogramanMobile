<?php

namespace App\Filament\Resources\Penggunas\Pages;

use App\Filament\Resources\Penggunas\PenggunaResource;
use Filament\Resources\Pages\ManageRecords;

class ManagePenggunas extends ManageRecords
{
    protected static string $resource = PenggunaResource::class;

    // Tanpa CreateAction: akun hanya dibuat dari aplikasi mobile.
    protected function getHeaderActions(): array
    {
        return [];
    }
}
