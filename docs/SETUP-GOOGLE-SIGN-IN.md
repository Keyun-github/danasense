# Setup Google Sign-In (Fase 1)

Langkah-langkah ini harus dilakukan pemilik akun, karena butuh login ke Google Cloud Console dan Supabase Dashboard. Kodenya sudah siap. Yang belum ada hanya Client ID dari Google.

Data proyek:

| | |
| --- | --- |
| Supabase project | `danasense` (ref `garqbvufnqrkafldkpde`, region Singapore) |
| Supabase URL | `https://garqbvufnqrkafldkpde.supabase.co` |
| Publishable key | `sb_publishable_HNDQbUQrLOmdd65_6x-cxQ_FU7_sqXU` (aman dipakai di aplikasi) |
| Package name Android | `com.danasense.app` |

## 1. Google Cloud Console

Buka <https://console.cloud.google.com/>.

1. Buat proyek baru, misalnya **DanaSense**.
2. Buka **Google Auth Platform** dan lengkapi **Branding**: nama aplikasi "DanaSense" dan email dukungan Anda.
3. Di **Audience**, pilih **External**, biarkan status publikasi **Testing**, lalu tambahkan email Google Anda sebagai **Test user**.
   Selama status Testing, hanya akun di daftar test user yang bisa login. Ini cocok untuk aplikasi pribadi.
4. Di **Clients**, buat **OAuth client** jenis **Web application**:
   - Nama: `DanaSense Web (Supabase)`
   - Authorized redirect URIs: `https://garqbvufnqrkafldkpde.supabase.co/auth/v1/callback`
   - Simpan **Client ID** dan **Client secret**.
5. Buat juga **OAuth client** jenis **Android**:
   - Package name: `com.danasense.app`
   - SHA-1: sidik jari keystore yang dipakai untuk build. Untuk build debug di komputer Anda:

     ```bash
     keytool -list -v -alias androiddebugkey -storepass android -keypass android \
       -keystore ~/.android/debug.keystore
     ```

     (Windows: `%USERPROFILE%\.android\debug.keystore`.) Salin baris `SHA1:`.
   - Client ini tidak perlu dimasukkan ke mana pun. Google hanya mencocokkan package name + SHA-1 aplikasi.
   - Nanti saat rilis (Fase 6), tambahkan satu client Android lagi dengan SHA-1 keystore rilis.

## 2. Supabase Dashboard

Buka <https://supabase.com/dashboard/project/garqbvufnqrkafldkpde/auth/providers>.

1. Pilih **Google** lalu aktifkan (**Enable**).
2. **Client IDs**: isi Client ID **Web** dari langkah 1.4.
3. **Client Secret (for OAuth)**: isi Client secret **Web** dari langkah 1.4.
4. Biarkan **Skip nonce check** mati.
5. Simpan.

## 3. Jalankan aplikasi

```bash
cd app
cp env/example.json env/dev.json
```

Isi `env/dev.json`:

```json
{
  "SUPABASE_URL": "https://garqbvufnqrkafldkpde.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_HNDQbUQrLOmdd65_6x-cxQ_FU7_sqXU",
  "GOOGLE_WEB_CLIENT_ID": "<Client ID Web dari langkah 1.4>",
  "GOOGLE_IOS_CLIENT_ID": ""
}
```

`env/dev.json` tidak ikut di-commit (ada di `.gitignore`).

```bash
flutter pub get
flutter run --dart-define-from-file=env/dev.json
```

Emulator harus memakai image **Google Play** (bukan "Google APIs" saja) dan sudah login akun Google, atau gunakan HP Android sungguhan.

## Kalau login gagal

| Pesan di aplikasi | Penyebab yang paling mungkin |
| --- | --- |
| "Konfigurasi Google Sign-In belum benar" | SHA-1 atau package name di client Android tidak cocok, atau `GOOGLE_WEB_CLIENT_ID` salah |
| "Gagal masuk ke server: ..." | Provider Google di Supabase belum aktif, atau Client ID Web di Supabase berbeda dengan yang di `env/dev.json` |
| Google menolak akun (mis. "akses diblokir") | Akun Google belum ditambahkan sebagai Test user |
| "Konfigurasi belum lengkap" saat aplikasi dibuka | Aplikasi dijalankan tanpa `--dart-define-from-file=env/dev.json` |
