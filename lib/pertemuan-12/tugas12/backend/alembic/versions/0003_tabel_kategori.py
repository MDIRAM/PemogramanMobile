"""tabel kategori dan kategori_id pada kegiatan

Revision ID: 0003
Revises: 0002
Create Date: 2026-12-13

"""
from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision = "0003"
down_revision = "0002"
branch_labels = None
depends_on = None

KATEGORI_AWAL = ["Makan", "Transport", "Belajar", "Hiburan", "Lainnya"]


def upgrade() -> None:
    kategori = op.create_table(
        "kategori",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("nama", sa.String(30), nullable=False, unique=True),
        sa.Column("urutan", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("aktif", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column(
            "created_at", sa.DateTime(), nullable=False, server_default=sa.func.now()
        ),
        sa.Column(
            "updated_at", sa.DateTime(), nullable=False, server_default=sa.func.now()
        ),
    )
    # Data awal sama dengan daftar tetap di pertemuan 7.
    op.bulk_insert(
        kategori,
        [{"nama": nama, "urutan": i + 1} for i, nama in enumerate(KATEGORI_AWAL)],
    )

    if op.get_bind().dialect.name == "sqlite":
        # SQLite tidak mendukung ADD CONSTRAINT; batch mode membuat ulang tabel.
        with op.batch_alter_table("kegiatan") as batch_op:
            batch_op.add_column(
                sa.Column("kategori_id", sa.Integer(), nullable=True)
            )
            batch_op.create_index(
                "ix_kegiatan_kategori_id", ["kategori_id"]
            )
            batch_op.create_foreign_key(
                "fk_kegiatan_kategori",
                "kategori",
                ["kategori_id"],
                ["id"],
                ondelete="RESTRICT",
            )

        # Migrasi data: teks kategori lama -> id kategori.
        op.execute(
            "UPDATE kegiatan SET kategori_id = "
            "(SELECT id FROM kategori WHERE nama = kegiatan.kategori) "
            "WHERE tipe = 'pengeluaran'"
        )

        with op.batch_alter_table("kegiatan") as batch_op:
            batch_op.drop_column("kategori")
    else:
        op.add_column(
            "kegiatan", sa.Column("kategori_id", sa.Integer(), nullable=True)
        )
        op.create_index(
            "ix_kegiatan_kategori_id", "kegiatan", ["kategori_id"]
        )
        op.create_foreign_key(
            "fk_kegiatan_kategori",
            "kegiatan",
            "kategori",
            ["kategori_id"],
            ["id"],
            ondelete="RESTRICT",
        )

        # Migrasi data: teks kategori lama -> id kategori (khusus MySQL).
        op.execute(
            "UPDATE kegiatan k JOIN kategori c ON c.nama = k.kategori "
            "SET k.kategori_id = c.id WHERE k.tipe = 'pengeluaran'"
        )
        op.drop_column("kegiatan", "kategori")


def downgrade() -> None:
    if op.get_bind().dialect.name == "sqlite":
        with op.batch_alter_table("kegiatan") as batch_op:
            batch_op.add_column(
                sa.Column(
                    "kategori",
                    sa.String(30),
                    nullable=False,
                    server_default="-",
                )
            )

        op.execute(
            "UPDATE kegiatan SET kategori = COALESCE("
            "(SELECT nama FROM kategori WHERE id = kegiatan.kategori_id), '-')"
        )

        with op.batch_alter_table("kegiatan") as batch_op:
            batch_op.drop_constraint(
                "fk_kegiatan_kategori", type_="foreignkey"
            )
            batch_op.drop_index("ix_kegiatan_kategori_id")
            batch_op.drop_column("kategori_id")
    else:
        op.add_column(
            "kegiatan",
            sa.Column(
                "kategori",
                sa.String(30),
                nullable=False,
                server_default="-",
            ),
        )
        op.execute(
            "UPDATE kegiatan k LEFT JOIN kategori c "
            "ON c.id = k.kategori_id "
            "SET k.kategori = COALESCE(c.nama, '-')"
        )
        op.drop_constraint(
            "fk_kegiatan_kategori", "kegiatan", type_="foreignkey"
        )
        op.drop_index("ix_kegiatan_kategori_id", table_name="kegiatan")
        op.drop_column("kegiatan", "kategori_id")

    op.drop_table("kategori")
