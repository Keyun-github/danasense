# Rilis Android: memasang DanaSense di HP

DanaSense dipasang dari laptop lewat kabel USB. Tidak perlu Play Store dan tidak perlu akun pengembang.

- Pertama kali: bagian 1, 2, lalu 3.
- Memperbarui: bagian 4.

Semua perintah bisa dijalankan dari folder mana pun.

## 1. Sekali saja: kunci rilis

Kunci rilis adalah tanda tangan aplikasi. HP hanya menerima pembaruan yang ditandatangani dengan kunci yang sama.

> **Penting.** Kunci dan kata sandinya tidak boleh masuk ke repo, chat, atau email. Orang yang punya keduanya bisa membuat aplikasi palsu yang diterima HP Anda sebagai pembaruan DanaSense.

### 1.1 Buat kuncinya

```bash
bash ~/Documents/GitHub/danasense/tools/release/make-key.sh
```

Skrip ini meminta kata sandi dua kali. Yang diketik tidak ditampilkan. Pakai minimal 12 karakter: huruf, angka, `-`, `_`, atau titik.

Hasilnya ada di folder `~/DanaSense-Kunci`:

| Berkas | Isi |
| --- | --- |
| `release.jks` | Kunci rilis |
| `key.properties` | Kata sandi kunci, dibaca saat membuat aplikasi |

Simpan kata sandinya di pengelola kata sandi. Catat **SHA-1** yang ditampilkan untuk langkah 1.3.

### 1.2 Salin foldernya

Kunci yang hilang tidak bisa dibuat ulang. Salin seluruh folder ke USB atau tempat lain di luar laptop. Ganti `NAMA-USB` dengan nama USB Anda:

```bash
cp -R ~/DanaSense-Kunci /Volumes/NAMA-USB/
```

Pastikan salinannya sama. Kedua baris harus menampilkan kode yang sama:

```bash
shasum -a 256 ~/DanaSense-Kunci/release.jks /Volumes/NAMA-USB/DanaSense-Kunci/release.jks
```

Kata sandinya ikut tersalin, jadi simpan USB itu di tempat aman.

### 1.3 Daftarkan SHA-1 di Google Cloud

Tanpa langkah ini, login Google gagal di versi rilis.

1. Buka <https://console.cloud.google.com/auth/clients> dan pilih proyek **DanaSense**.
2. Buat **OAuth client** baru jenis **Android**:
   - Nama: `DanaSense Android (rilis)`
   - Package name: `com.danasense.app`
   - SHA-1: yang ditampilkan di langkah 1.1
3. Simpan. **Jangan hapus** client Android yang lama; itu dipakai saat pengembangan.

Tidak ada yang perlu diubah di Supabase. Google bisa butuh beberapa menit sampai beberapa jam sebelum client baru berlaku.

Untuk melihat SHA-1 itu lagi, jalankan perintah ini, ketik kata sandinya, lalu cari baris `SHA1:`

```bash
keytool -list -v -keystore ~/DanaSense-Kunci/release.jks -alias danasense
```

## 2. Siapkan HP

1. Buka **Setelan → Tentang ponsel**, lalu ketuk **Nomor build** tujuh kali. Di Samsung, nomor itu ada di **Informasi perangkat lunak**. Di Xiaomi, ketuk **versi OS** atau **versi MIUI**.
2. Buka **Opsi pengembang**, lalu nyalakan **Debugging USB**.
3. Kerjakan tambahan untuk merek HP Anda:

   | Merek | Tambahan |
   | --- | --- |
   | Samsung | Matikan **Pemblokir Otomatis** (Auto Blocker) di **Setelan → Keamanan dan privasi**. Fitur ini memblokir perintah lewat kabel USB |
   | Xiaomi, Redmi, POCO | Nyalakan juga **Instal via USB** di Opsi pengembang |

4. Sambungkan HP ke laptop. Di HP muncul "Izinkan debugging USB?". Ketuk **Izinkan**.
5. Periksa sambungannya:

```bash
adb devices
```

HP harus muncul dengan tulisan `device` di belakangnya.

## 3. Buat dan pasang aplikasinya

Buat aplikasinya:

```bash
cd ~/Documents/GitHub/danasense/app && flutter build apk --release --dart-define-from-file=env/dev.json
```

Lanjutkan hanya kalau muncul `✓ Built`. Kalau gagal, berkas APK dari build sebelumnya bisa masih ada.

Pasang ke HP:

```bash
adb -d install -r ~/Documents/GitHub/danasense/app/build/app/outputs/flutter-apk/app-release.apk
```

Tunggu sampai muncul `Success`, lalu buka DanaSense dan masuk dengan Google.

Setelah selesai, matikan lagi **Debugging USB**. Di Samsung, nyalakan lagi **Pemblokir Otomatis**. Di Xiaomi, matikan lagi **Instal via USB**.

## 4. Memperbarui

1. Di `app/pubspec.yaml`, naikkan versinya. Angka setelah `+` harus selalu naik, misalnya `1.0.0+1` menjadi `1.0.1+2`.
2. Nyalakan **Debugging USB** dan tambahan merek HP seperti di bagian 2, lalu ulangi bagian 3.

Anda tetap masuk, dan tidak perlu login lagi.

> **Jangan jalankan `flutter install` atau `flutter run` ke HP ini.** Keduanya bisa menghapus DanaSense yang terpasang lebih dulu, sehingga Anda harus login lagi. Untuk pengembangan, pakai emulator.

## 5. Kalau gagal

| Pesan | Penyebab | Yang dilakukan |
| --- | --- | --- |
| `Kunci rilis tidak lengkap di …` | Folder `~/DanaSense-Kunci` tidak ada atau isinya kurang | Kembalikan folder itu dari salinan. Kalau kunci belum pernah dibuat, kerjakan bagian 1 |
| `no devices/emulators found` | HP tidak terbaca | Pakai kabel data, bukan kabel yang hanya mengisi daya. Periksa Debugging USB dan, di Samsung, Pemblokir Otomatis |
| `unauthorized` | Izin di HP belum diberikan | Buka kunci layar HP, lalu ketuk **Izinkan** |
| `INSTALL_FAILED_USER_RESTRICTED` | HP menolak pemasangan lewat USB | Nyalakan **Instal via USB**, lalu setujui pemasangan di layar HP |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | DanaSense di HP ditandatangani dengan kunci lain | Hapus DanaSense dari HP, lalu pasang lagi. Anda perlu login lagi; data tetap ada di cloud |
| `INSTALL_FAILED_VERSION_DOWNGRADE` | Versi di HP lebih baru | Naikkan angka setelah `+` di `app/pubspec.yaml`, lalu buat ulang aplikasinya |
| `INSTALL_FAILED_INSUFFICIENT_STORAGE` | Penyimpanan HP penuh | Kosongkan ruang di HP |
| Login Google gagal, atau layar Google menutup tanpa pesan | SHA-1 belum cocok, atau client baru belum berlaku | Cocokkan SHA-1 dan package name di langkah 1.3. Kalau sudah benar, tunggu dan coba lagi nanti |
| "Konfigurasi belum lengkap" di aplikasi | Aplikasi dibuat tanpa `env/dev.json` | Ulangi bagian 3 dengan perintah lengkapnya |

## 6. Kunci hilang, HP baru, laptop baru

Data keuangan Anda ada di cloud, jadi tidak ikut hilang di ketiga keadaan ini.

**Kunci hilang.** Kalau ada salinannya, kembalikan folder itu ke `~/DanaSense-Kunci`. Kalau tidak ada:

1. Buat kunci baru dan daftarkan SHA-1-nya (bagian 1).
2. Hapus DanaSense dari HP.
3. Pasang lagi (bagian 3), lalu login.

**HP baru.** Kerjakan bagian 2 dan 3, lalu login. Login sengaja tidak ikut disalin ke HP baru oleh Android.

**Laptop baru.** Selain repo ini, salin dua hal yang tidak ada di GitHub:

- folder `~/DanaSense-Kunci`
- berkas `app/env/dev.json`
