from sqlalchemy import create_engine

from .config import settings

# Periksa koneksi sebelum dipakai, terutama setelah MySQL sempat restart.
engine = create_engine(settings.database_url, pool_pre_ping=True)
