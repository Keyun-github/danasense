#!/bin/bash
# Makes the key that signs DanaSense for Android, once. See docs/RILIS-ANDROID.md.
# The password is typed here and goes only into key.properties, which Gradle reads.
set -euo pipefail
umask 077
export LC_ALL=C # So that A-Z means only those letters.

# Outside the repo: `git clean -fdx` also deletes ignored files.
folder="${DANASENSE_KEY_DIR:-$HOME/DanaSense-Kunci}"
key="$folder/release.jks"
properties="$folder/key.properties"

stop() {
  echo "$1" >&2
  exit 1
}

if [[ -e "$key" || -e "$properties" ]]; then
  stop "Kunci sudah ada di $folder. Tidak ada yang diubah."
fi

echo "Buat kata sandi untuk kunci rilis: minimal 12 karakter, dari huruf, angka, - _ atau titik."
echo "Yang diketik tidak ditampilkan."
IFS= read -rsp "Kata sandi: " password || true
echo
# Other characters mean something in key.properties.
if [[ ! "$password" =~ ^[A-Za-z0-9._-]{12,}$ ]]; then
  stop "Pakai minimal 12 karakter: huruf, angka, - _ atau titik. Tidak ada yang dibuat."
fi
IFS= read -rsp "Ulangi kata sandi: " repeated || true
echo
if [[ "$password" != "$repeated" ]]; then
  stop "Kata sandi tidak sama. Tidak ada yang dibuat."
fi

mkdir -p "$folder"
chmod 700 "$folder"
trap 'rm -f "$key" "$properties"' EXIT # Until both are complete.

# Through the environment: other programs can read the arguments.
if ! output=$(KEY_PASSWORD="$password" keytool -genkeypair -keystore "$key" -storetype PKCS12 \
  -storepass:env KEY_PASSWORD -alias danasense -keyalg RSA -keysize 2048 -validity 10000 \
  -dname "CN=DanaSense" 2>&1); then
  stop "Kunci gagal dibuat. $output"
fi
sha1=$(KEY_PASSWORD="$password" keytool -list -v -keystore "$key" -storepass:env KEY_PASSWORD \
  -alias danasense | sed -n 's/.*SHA1: //p')
printf 'storeFile=release.jks\nstorePassword=%s\nkeyAlias=danasense\nkeyPassword=%s\n' \
  "$password" "$password" >"$properties"
trap - EXIT

cat <<END

Kunci selesai dibuat di $folder

Untuk Google Cloud:
  Nama paket: com.danasense.app
  SHA-1:      $sha1

Salin folder ini ke tempat lain sekarang, dan simpan kata sandinya di pengelola kata sandi.
Tanpa kunci ini, DanaSense yang sudah terpasang tidak bisa diperbarui.
END
