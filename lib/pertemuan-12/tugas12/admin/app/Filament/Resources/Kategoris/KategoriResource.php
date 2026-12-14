<?php

namespace App\Filament\Resources\Kategoris;

use App\Filament\Resources\Kategoris\Pages\ManageKategoris;
use App\Models\Kategori;
use BackedEnum;
use Filament\Actions\BulkAction;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Columns\ToggleColumn;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Collection;

class KategoriResource extends Resource
{
    protected static ?string $model = Kategori::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedTag;

    protected static ?string $recordTitleAttribute = 'nama';

    protected static ?string $modelLabel = 'kategori';

    protected static ?string $pluralModelLabel = 'kategori';

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('nama')
                ->required()
                ->maxLength(30)
                ->unique(ignoreRecord: true),
            TextInput::make('urutan')
                ->numeric()
                ->minValue(0)
                ->default(0)
                ->helperText('Urutan tampil di aplikasi (kecil di depan).'),
            Toggle::make('aktif')
                ->default(true)
                ->helperText('Kategori nonaktif tidak muncul di aplikasi.'),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('urutan')
            ->reorderable('urutan')
            ->columns([
                TextColumn::make('nama')->searchable(),
                TextColumn::make('urutan')->sortable(),
                ToggleColumn::make('aktif'),
                TextColumn::make('kegiatan_count')
                    ->counts('kegiatan')
                    ->label('Dipakai')
                    ->suffix(' kegiatan'),
            ])
            ->recordActions([
                EditAction::make(),
                // Kategori yang sudah dipakai tidak boleh dihapus (FK RESTRICT).
                DeleteAction::make()
                    ->hidden(fn (Kategori $record): bool => $record->kegiatan()->exists()),
            ])
            ->toolbarActions([
                // Latihan mandiri 2: nonaktifkan banyak kategori sekaligus.
                BulkAction::make('nonaktifkan')
                    ->label('Nonaktifkan')
                    ->requiresConfirmation()
                    ->modalHeading('Nonaktifkan kategori terpilih?')
                    ->modalDescription('Kategori nonaktif tidak muncul di aplikasi, tetapi kegiatan lama tetap menyimpan kategorinya.')
                    ->action(fn (Collection $records) => $records->each->update(['aktif' => false]))
                    ->deselectRecordsAfterCompletion(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManageKategoris::route('/'),
        ];
    }
}
