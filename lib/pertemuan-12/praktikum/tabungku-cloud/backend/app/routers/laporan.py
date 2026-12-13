from datetime import date, timedelta

from fastapi import APIRouter, HTTPException, Query, status
from sqlalchemy import case, func, select

from ..deps import DbSession, UserAktif
from ..models import Kegiatan, Kategori, Tipe
from ..schemas import LaporanHarian, LaporanRentang, TotalKategori

router = APIRouter(prefix="/laporan", tags=["laporan"])


def _kolom_ringkasan():
    return (
        func.count(Kegiatan.id).label("jumlah_kegiatan"),
        func.coalesce(
            func.sum(case((Kegiatan.selesai.is_(True), 1), else_=0)), 0
        ).label("selesai"),
        func.coalesce(
            func.sum(
                case((Kegiatan.tipe == Tipe.pemasukan, Kegiatan.nominal), else_=0)
            ),
            0,
        ).label("pemasukan"),
        func.coalesce(
            func.sum(
                case((Kegiatan.tipe == Tipe.pengeluaran, Kegiatan.nominal), else_=0)
            ),
            0,
        ).label("pengeluaran"),
    )


def _buat_laporan(tanggal: date, baris, per_kategori) -> LaporanHarian:
    pemasukan = int(baris.pemasukan or 0)
    pengeluaran = int(baris.pengeluaran or 0)
    return LaporanHarian(
        tanggal=tanggal,
        jumlah_kegiatan=int(baris.jumlah_kegiatan or 0),
        selesai=int(baris.selesai or 0),
        pemasukan=pemasukan,
        pengeluaran=pengeluaran,
        tabungan=pemasukan - pengeluaran,
        per_kategori=[
            TotalKategori(kategori=kategori, total=int(total or 0))
            for kategori, total in per_kategori
        ],
    )


@router.get("/harian", response_model=LaporanHarian)
def laporan_harian(
    db: DbSession,
    user: UserAktif,
    tanggal: date = Query(..., description="Format YYYY-MM-DD"),
):
    filter_user = (
        Kegiatan.user_id == user.id,
        Kegiatan.tanggal == tanggal,
    )
    stmt = select(*_kolom_ringkasan()).where(*filter_user)
    baris = db.execute(stmt).one()

    per_kategori = db.execute(
        select(
            Kategori.nama.label("kategori"),
            func.coalesce(func.sum(Kegiatan.nominal), 0).label("total"),
        )
        .join(Kegiatan.kategori)
        .where(*filter_user, Kegiatan.tipe == Tipe.pengeluaran)
        .group_by(Kategori.nama)
        .order_by(func.sum(Kegiatan.nominal).desc())
    ).all()

    return _buat_laporan(tanggal, baris, per_kategori)


@router.get("/rentang", response_model=LaporanRentang)
def laporan_rentang(
    db: DbSession,
    user: UserAktif,
    mulai: date = Query(..., description="Format YYYY-MM-DD"),
    sampai: date = Query(..., description="Format YYYY-MM-DD"),
):
    jumlah_hari = (sampai - mulai).days + 1
    if jumlah_hari < 1:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST,
            "Tanggal mulai tidak boleh setelah sampai",
        )
    if jumlah_hari > 31:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST, "Rentang maksimal 31 hari"
        )

    filter_user = (
        Kegiatan.user_id == user.id,
        Kegiatan.tanggal.between(mulai, sampai),
    )
    stmt = (
        select(Kegiatan.tanggal, *_kolom_ringkasan())
        .where(*filter_user)
        .group_by(Kegiatan.tanggal)
    )
    peta = {baris.tanggal: baris for baris in db.execute(stmt).all()}

    kategori_rows = db.execute(
        select(
            Kegiatan.tanggal,
            Kategori.nama.label("kategori"),
            func.coalesce(func.sum(Kegiatan.nominal), 0).label("total"),
        )
        .join(Kegiatan.kategori)
        .where(*filter_user, Kegiatan.tipe == Tipe.pengeluaran)
        .group_by(Kegiatan.tanggal, Kategori.nama)
        .order_by(Kegiatan.tanggal, func.sum(Kegiatan.nominal).desc())
    ).all()
    peta_kategori: dict[date, list[tuple[str, int]]] = {}
    for baris in kategori_rows:
        peta_kategori.setdefault(baris.tanggal, []).append(
            (baris.kategori, baris.total)
        )

    hari: list[LaporanHarian] = []
    sekarang = mulai
    while sekarang <= sampai:
        baris = peta.get(sekarang)
        if baris is None:
            hari.append(
                LaporanHarian(
                    tanggal=sekarang,
                    jumlah_kegiatan=0,
                    selesai=0,
                    pemasukan=0,
                    pengeluaran=0,
                    tabungan=0,
                    per_kategori=[],
                )
            )
        else:
            hari.append(
                _buat_laporan(
                    sekarang, baris, peta_kategori.get(sekarang, [])
                )
            )
        sekarang += timedelta(days=1)

    return LaporanRentang(mulai=mulai, sampai=sampai, hari=hari)
