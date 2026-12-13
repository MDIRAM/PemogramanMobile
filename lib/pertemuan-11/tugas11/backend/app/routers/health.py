from datetime import datetime

from fastapi import APIRouter

router = APIRouter(tags=["health"])


@router.get("/health")
def health():
    """Dipakai aplikasi Flutter untuk memastikan server dapat dihubungi."""
    return {
        "status": "ok",
        "waktu_server": datetime.now().isoformat(timespec="seconds"),
    }
