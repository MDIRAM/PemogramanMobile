<?php

namespace App\Filament\Resources\Penggunas;

use App\Filament\Resources\Penggunas\Pages\ManagePenggunas;
use App\Models\Pengguna;
use BackedEnum;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Columns\ToggleColumn;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;

class PenggunaResource extends Resource
{
    protected static ?string $model = Pengguna::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedUsers;

    protected static ?string $recordTitleAttribute = 'nama';

    protected static ?string $modelLabel = 'pengguna';

    protected static ?string $pluralModelLabel = 'pengguna';

    public static function canCreate(): bool
    {
        // Akun dibuat dari aplikasi mobile (POST /auth/register).
        return false;
    }

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('nama')
                ->required()
                ->maxLength(100),
            TextInput::make('email')
                ->email()
                ->disabled()
                ->dehydrated(false),
            TextInput::make('target_harian')
                ->label('Target harian (Rp)')
                ->numeric()
                ->minValue(0)
                ->default(20000),
            Toggle::make('aktif')
                ->helperText('Nonaktif membuat pengguna tidak bisa login dan request-nya dibalas 403.'),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('nama')->searchable(),
                TextColumn::make('email')->searchable(),
                TextColumn::make('target_harian')
                    ->label('Target harian')
                    ->money('IDR', locale: 'id', decimalPlaces: 0)
                    ->sortable(),
                TextColumn::make('kegiatan_count')
                    ->counts('kegiatan')
                    ->label('Kegiatan')
                    ->suffix(' kegiatan'),
                // Latihan mandiri 1: total nominal pengeluaran per pengguna.
                TextColumn::make('pengeluaran_sum_nominal')
                    ->sum('pengeluaran', 'nominal')
                    ->label('Total pengeluaran')
                    ->money('IDR', locale: 'id', decimalPlaces: 0)
                    ->placeholder('Rp 0'),
                ToggleColumn::make('aktif'),
                TextColumn::make('created_at')
                    ->label('Terdaftar')
                    ->date('d M Y')
                    ->sortable(),
            ])
            ->filters([
                TernaryFilter::make('aktif')
                    ->label('Status akun')
                    ->placeholder('Semua akun')
                    ->trueLabel('Aktif')
                    ->falseLabel('Nonaktif'),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManagePenggunas::route('/'),
        ];
    }
}
