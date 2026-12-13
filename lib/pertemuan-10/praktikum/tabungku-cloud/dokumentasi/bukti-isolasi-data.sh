#!/usr/bin/env bash
# Bukti isolasi data dan refresh token untuk Tugas Pertemuan 10.
# Jalankan backend lebih dulu, lalu: bash dokumentasi/bukti-isolasi-data.sh
set -euo pipefail

BASE="${BASE:-http://127.0.0.1:8011}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

panggil() {
  local method="$1" path="$2" token="${3:-}" data="${4:-}"
  local args=(-s -o "$TMP/body" -w '%{http_code}' -X "$method" "$BASE$path")
  [[ -n "$token" ]] && args+=(-H "Authorization: Bearer $token")
  [[ -n "$data" ]] && args+=(-H 'Content-Type: application/json' -d "$data")
  local kode
  kode="$(curl "${args[@]}")"
  printf '\n%s %s\nHTTP %s\n' "$method" "$path" "$kode"
  jq . "$TMP/body" 2>/dev/null || cat "$TMP/body"
  echo
}

echo "=== BUKTI ISOLASI DATA PERTEMUAN 10 ==="

panggil POST /auth/register "" \
  '{"nama":"Budi","email":"budi@contoh.id","password":"rahasia123"}'
panggil POST /auth/register "" \
  '{"nama":"Ani","email":"ani@contoh.id","password":"rahasia123"}'

BUDI_TOKEN="$(curl -s -X POST "$BASE/auth/login" \
  -d 'username=budi@contoh.id&password=rahasia123' | jq -r .access_token)"
BUDI_REFRESH="$(curl -s -X POST "$BASE/auth/login" \
  -d 'username=budi@contoh.id&password=rahasia123' | jq -r .refresh_token)"
ANI_TOKEN="$(curl -s -X POST "$BASE/auth/login" \
  -d 'username=ani@contoh.id&password=rahasia123' | jq -r .access_token)"

ID_BUDI="$(curl -s -X POST "$BASE/kegiatan" \
  -H "Authorization: Bearer $BUDI_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"judul":"Makan siang","tanggal":"2026-10-06","tipe":"pengeluaran","nominal":15000,"kategori":"Makan"}' \
  | jq -r .id)"

panggil GET "/kegiatan/$ID_BUDI" "$BUDI_TOKEN"
panggil GET "/kegiatan" "$ANI_TOKEN"
panggil GET "/kegiatan/$ID_BUDI" "$ANI_TOKEN"
panggil PATCH "/kegiatan/$ID_BUDI" "$ANI_TOKEN" '{"selesai":true}'
panggil DELETE "/kegiatan/$ID_BUDI" "$ANI_TOKEN"
panggil GET "/kegiatan/$ID_BUDI" "$BUDI_TOKEN"

echo "=== REFRESH TOKEN ==="
python3 - "$BUDI_TOKEN" "$BUDI_REFRESH" <<'PY'
import base64, json, sys
for nama, token in zip(("access", "refresh"), sys.argv[1:]):
    payload = token.split(".")[1]
    payload += "=" * (-len(payload) % 4)
    data = json.loads(base64.urlsafe_b64decode(payload))
    print(f"{nama}: sub={data['sub']} jenis={data['jenis']} umur={(data['exp']-data['iat'])//60} menit")
PY

PASANGAN="$(curl -s -X POST "$BASE/auth/refresh" \
  -H 'Content-Type: application/json' \
  -d "{\"refresh_token\":\"$BUDI_REFRESH\"}")"
echo "$PASANGAN" | jq .
ACCESS_BARU="$(echo "$PASANGAN" | jq -r .access_token)"
REFRESH_BARU="$(echo "$PASANGAN" | jq -r .refresh_token)"

panggil GET /users/me "$ACCESS_BARU"
panggil GET /users/me "$REFRESH_BARU"
panggil POST /auth/refresh "" "{\"refresh_token\":\"$BUDI_TOKEN\"}"
panggil POST /auth/refresh "" "{\"refresh_token\":\"$REFRESH_BARU\"}"

echo "=== SELESAI ==="
