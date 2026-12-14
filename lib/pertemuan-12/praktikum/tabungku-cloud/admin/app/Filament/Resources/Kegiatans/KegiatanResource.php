<?php

namespace App\Filament\Resources\Kegiatans;

use App\Filament\Resources\Kegiatans\Pages\ManageKegiatans;
use App\Models\Kegiatan;
use App\Models\Pengguna;
use BackedEnum;
use Carbon\Carbon;
use Filament\Actions\DeleteAction;
use Filament\Actions\ViewAction;
use Filament\Forms\Components\DatePicker;
use Filament\Infolists\Components\IconEntry;
use Filament\Infolists\Components\TextEntry;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\Filter;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

class KegiatanResource extends Resource
{
    protected static ?string $model = Kegiatan::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedRectangleStack;

    protected static ?string $recordTitleAttribute = 'judul';

    protected static ?string $modelLabel = 'kegiatan';

    protected static ?string $pluralModelLabel = 'kegiatan';

    private const TIPE = [
        'tanpa' => 'Tanpa tipe',
        'pemasukan' => 'Pemasukan',
        'pengeluaran' => 'Pengeluaran',
    ];

    public static function canCreate(): bool
    {
        // Kegiatan dibuat dari aplikasi mobile; dashboard hanya membaca.
        return false;
    }

    public static function infolist(Schema $schema): Schema
    {
        return $schema->components([
            TextEntry::make('tanggal')->date('d M Y'),
            TextEntry::make('judul'),
            TextEntry::make('pengguna.nama')->label('Pengguna'),
            TextEntry::make('tipe')
                ->formatStateUsing(fn (string $state): string => self::TIPE[$state] ?? $state)
                ->badge()
                ->color(fn (string $state): string => match ($state) {
                    'pemasukan' => 'success',
                    'pengeluaran' => 'danger',
                    default => 'gray',
                }),
            TextEntry::make('nominal')->money('IDR', locale: 'id', decimalPlaces: 0),
            TextEntry::make('kategori.nama')->label('Kategori')->placeholder('-'),
            IconEntry::make('selesai')->boolean(),
            TextEntry::make('created_at')->label('Dibuat')->dateTime('d M Y H:i'),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('tanggal')->date('d M Y')->sortable(),
                TextColumn::make('judul')->searchable(),
                TextColumn::make('pengguna.nama')->label('Pengguna')->searchable(),
                TextColumn::make('tipe')
                    ->badge()
                    ->formatStateUsing(fn (string $state): string => self::TIPE[$state] ?? $state)
                    ->color(fn (string $state): string => match ($state) {
                        'pemasukan' => 'success',
                        'pengeluaran' => 'danger',
                        default => 'gray',
                    }),
                TextColumn::make('nominal')
                    ->money('IDR', locale: 'id', decimalPlaces: 0)
                    ->sortable(),
                TextColumn::make('kategori.nama')->label('Kategori')->placeholder('-'),
                IconColumn::make('selesai')->boolean(),
            ])
            ->filters([
                SelectFilter::make('tipe')
                    ->label('Tipe')
                    ->options(self::TIPE),
                SelectFilter::make('kategori_id')
                    ->label('Kategori')
                    ->relationship('kategori', 'nama')
                    ->searchable()
                    ->preload(),
                SelectFilter::make('user_id')
                    ->label('Pengguna')
                    ->relationship('pengguna', 'nama')
                    // Latihan mandiri 1: cari pengguna lewat nama atau email.
                    ->searchable(['nama', 'email'])
                    ->getOptionLabelFromRecordUsing(
                        fn (Pengguna $record): string => "{$record->nama} ({$record->email})",
                    )
                    ->preload(),
                Filter::make('tanggal')
                    ->label('Rentang tanggal')
                    ->schema([
                        DatePicker::make('dari')->label('Dari tanggal'),
                        DatePicker::make('sampai')->label('Sampai tanggal'),
                    ])
                    ->columns(2)
                    ->query(function (Builder $query, array $data): Builder {
                        return $query
                            ->when(
                                $data['dari'] ?? null,
                                fn (Builder $q, string $tanggal): Builder => $q
                                    ->whereDate('tanggal', '>=', $tanggal),
                            )
                            ->when(
                                $data['sampai'] ?? null,
                                fn (Builder $q, string $tanggal): Builder => $q
                                    ->whereDate('tanggal', '<=', $tanggal),
                            );
                    })
                    ->indicateUsing(function (array $data): array {
                        $indikator = [];
                        if ($data['dari'] ?? null) {
                            $indikator[] = 'Dari '.Carbon::parse($data['dari'])->format('d M Y');
                        }
                        if ($data['sampai'] ?? null) {
                            $indikator[] = 'Sampai '.Carbon::parse($data['sampai'])->format('d M Y');
                        }

                        return $indikator;
                    }),
            ])
            ->recordActions([
                ViewAction::make(),
                DeleteAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManageKegiatans::route('/'),
        ];
    }
}
