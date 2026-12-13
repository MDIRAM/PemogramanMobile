from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Konfigurasi dibaca dari environment variable (diisi docker-compose)."""

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    database_url: str = (
        "mysql+pymysql://tabungku:rahasia_tabungku@localhost:3307/tabungku"
    )

    # JWT: kunci rahasia WAJIB diganti lewat .env (JWT_SECRET).
    jwt_secret: str = "kunci-pengembangan-jangan-dipakai-di-produksi"
    jwt_algoritma: str = "HS256"

    # Tugas: access token pendek, refresh token panjang.
    access_token_menit: int = 15
    refresh_token_hari: int = 7


settings = Settings()
