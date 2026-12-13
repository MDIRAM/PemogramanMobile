from datetime import datetime, timedelta, timezone

import jwt
from pwdlib import PasswordHash

from .config import settings

# Argon2: algoritma hash password yang direkomendasikan saat ini.
_hasher = PasswordHash.recommended()


def hash_password(password: str) -> str:
    return _hasher.hash(password)


def cek_password(password: str, hash_tersimpan: str) -> bool:
    return _hasher.verify(password, hash_tersimpan)


def buat_token(user_id: int, jenis: str) -> str:
    """jenis: "access" (pendek) atau "refresh" (panjang)."""
    sekarang = datetime.now(timezone.utc)
    if jenis == "access":
        kedaluwarsa = sekarang + timedelta(minutes=settings.access_token_menit)
    elif jenis == "refresh":
        kedaluwarsa = sekarang + timedelta(days=settings.refresh_token_hari)
    else:
        raise ValueError("jenis token tidak dikenal")
    payload = {
        "sub": str(user_id),  # subject: pemilik token
        "jenis": jenis,
        "iat": sekarang,  # issued at
        "exp": kedaluwarsa,
    }
    return jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algoritma)


def buat_access_token(user_id: int) -> str:
    return buat_token(user_id, "access")


def buat_refresh_token(user_id: int) -> str:
    return buat_token(user_id, "refresh")


def baca_token(token: str, jenis_diharapkan: str | None = None) -> dict:
    """Melempar jwt.InvalidTokenError bila token rusak, palsu, atau kedaluwarsa.

    Bila [jenis_diharapkan] diisi, token dengan jenis lain juga ditolak. Ini
    mencegah refresh token dipakai sebagai access token (dan sebaliknya).
    """
    payload = jwt.decode(
        token, settings.jwt_secret, algorithms=[settings.jwt_algoritma]
    )
    if jenis_diharapkan is not None and payload.get("jenis") != jenis_diharapkan:
        raise jwt.InvalidTokenError("jenis token tidak sesuai")
    return payload
