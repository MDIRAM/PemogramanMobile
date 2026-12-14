"""Isi data contoh untuk dashboard dan uji ujung ke ujung.

Jalankan dari folder backend di dalam container:
    docker compose exec api python -m scripts.seed_demo

Tiga akun dibuat dengan password ``rahasia123``:
    ani@contoh.id, budi@contoh.id, citra@contoh.id
"""
from datetime import date, timedelta
import random

from sqlalchemy import select

from app.database import SessionLocal
from app.models import Kegiatan, Kategori, Tipe, User
from app.security import hash_password

PASSWORD = "rahasia123"
AKUN = [
    ("Ani", "ani@contoh.id", 25000),
    ("Budi", "budi@contoh.id", 50000),
    ("Citra", "citra@contoh.id", 100000),
]
JUDUL_PENGELUARAN = {
    "Makan": ["Makan siang", "Sarapan", "Kopi", "Makan malam"],
    "Transport": ["Ongkos bus", "Bensin", "Parkir", "Ojek online"],
    "Belajar": ["Buku catatan", "Fotokopi", "Kursus online", "Alat tulis"],
    "Hiburan": ["Nonton film", "Langganan musik", "Game", "Jalan-jalan"],
    "Lainnya": ["Kebutuhan kecil", "Donasi", "Perbaikan", "Lain-lain"],
}
JUDUL_PEMASUKAN = ["Uang saku", "Gaji sampingan", "Hadiah", "Penjualan"]


def _kategori(db) -> list[Kategori]:
    daftar = db.scalars(select(Kategori).order_by(Kategori.urutan)).all()
    if daftar:
        return daftar
    for i, nama in enumerate(
        ["Makan", "Transport", "Belajar", "Hiburan", "Lainnya"]
    ):
        db.add(Kategori(nama=nama, urutan=i + 1))
    db.commit()
    return db.scalars(select(Kategori).order_by(Kategori.urutan)).all()


def main() -> None:
    random.seed(42)
    db = SessionLocal()
    try:
        kategori = _kategori(db)
        pengguna = []
        for nama, email, target in AKUN:
            user = db.scalar(select(User).where(User.email == email))
            if user is None:
                user = User(
                    nama=nama,
                    email=email,
                    password_hash=hash_password(PASSWORD),
                    target_harian=target,
                )
                db.add(user)
                db.flush()
            pengguna.append(user)
        db.commit()

        hari_ini = date.today()
        for user in pengguna:
            sudah_ada = db.scalar(
                select(Kegiatan.id).where(Kegiatan.user_id == user.id).limit(1)
            )
            if sudah_ada:
                continue
            for mundur in range(30):
                tanggal = hari_ini - timedelta(days=mundur)
                # 1–3 pengeluaran per hari.
                for _ in range(random.randint(1, 3)):
                    kat = random.choice(kategori)
                    db.add(
                        Kegiatan(
                            user_id=user.id,
                            judul=random.choice(JUDUL_PENGELUARAN[kat.nama]),
                            tanggal=tanggal,
                            selesai=random.random() < 0.6,
                            tipe=Tipe.pengeluaran,
                            nominal=random.choice([5000, 10000, 15000, 25000, 40000]),
                            kategori_id=kat.id,
                        )
                    )
                # Pemasukan beberapa hari sekali.
                if random.random() < 0.35:
                    db.add(
                        Kegiatan(
                            user_id=user.id,
                            judul=random.choice(JUDUL_PEMASUKAN),
                            tanggal=tanggal,
                            selesai=True,
                            tipe=Tipe.pemasukan,
                            nominal=random.choice([50000, 100000, 150000, 250000]),
                            kategori_id=None,
                        )
                    )
                # Kegiatan tanpa tipe untuk variasi.
                if random.random() < 0.2:
                    db.add(
                        Kegiatan(
                            user_id=user.id,
                            judul="Cek catatan",
                            tanggal=tanggal,
                            selesai=random.random() < 0.5,
                            tipe=Tipe.tanpa,
                            nominal=0,
                            kategori_id=None,
                        )
                    )
            db.commit()
        print("Data contoh siap: 3 akun, kegiatan 30 hari terakhir.")
    finally:
        db.close()


if __name__ == "__main__":
    main()
