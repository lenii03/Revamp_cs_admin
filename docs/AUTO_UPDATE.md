# Auto Update CS Admin (Appcast)

Dokumen ini menjelaskan cara kerja update otomatis CS Admin (Windows), perbandingannya
dengan aplikasi OLT dan Monitoring, konfigurasi, sisi server, dan cara merilis versi baru.

Panduan langkah demi langkah untuk merilis (termasuk upload lewat `upload_release.bat`,
WinSCP, dan SSH) ada di folder rilis:
`E:\MyProject\CS_Admin\el_csadmin_Release\PANDUAN_RILIS.txt`.

---

## 1. Ringkasan

- Mekanismenya **diseragamkan dengan aplikasi OLT** (`DHOLTDesktop`, fitur `app_update`).
- CS Admin membaca file **`appcast.xml`** (format Sparkle RSS). Isinya daftar versi, link
  paket zip, ukuran, tanda tangan, dan catatan rilis.
- Ada **satu server update**. Alamatnya **ditanam saat build** dari `APPCAST_URL` di
  `config/prod.json`. User tidak perlu mengisi apa pun. `APPCAST_URL` kosong berarti
  update mati.
- Paket update berupa **zip yang ditandatangani** (ECDSA P-256). Paket yang tanda
  tangannya tidak cocok dengan kunci publik di dalam aplikasi langsung ditolak.
- Ada tiga jenis update: **Biasa**, **Penting**, dan **Wajib** (lihat bagian 4).
- Update dipasang dengan **mengganti seluruh folder aplikasi** lewat script `.cmd`
  kecil yang jalan setelah CS Admin tertutup, lalu CS Admin dibuka lagi.

## 2. Perbandingan dengan OLT dan Monitoring

| | OLT | CS Admin |
|---|---|---|
| Alamat appcast | `APPCAST_URL` dari config, satu server | **Sama** |
| Saklar on/off | `APPCAST_URL` kosong = mati | **Sama** |
| Aturan http | http dan https diterima | **Sama**. Paket tetap wajib lolos cek tanda tangan |
| Cek saat aplikasi dibuka | Sebelum socket connect, maks. 5 detik. Server mati/timeout = tetap jalan | **Sama**, di splash sebelum Login |
| Update Wajib | Layar "Pembaruan wajib", socket tidak connect | Layar **"Update required"**, Login tidak terbuka |
| Info di halaman login | Label kecil "versi baru tersedia" | **Sama** (`UpdateLoginNotice`) |
| Cek setelah login | 2 menit setelah login, lalu tiap 60 menit | **Sama** |
| Cek manual | Settings > tab Update | Menu **Updates** di sidebar |
| Link zip di appcast | Alamat lengkap (`--base-url`) | **Relatif** (`2.0.8_9/CSAdmin-2.0.8-win64.zip`), jadi isi `dist\` bisa disalin apa adanya lewat WinSCP |
| Script rilis | Server diambil dari folder `APPCAST_URL` (cukup Enter) | **Sama** |
| Upload | HTTP PUT, SSH/scp, atau manual | `upload_release.bat` (HTTP PUT), WinSCP, atau SSH/scp |
| Platform | Windows + macOS | Windows saja |
| File yang dibawa saat update | – | `csLog.csv` disalin ke folder versi baru |

Monitoring memakai pola yang sama (`APPCAST_URL` di `config/prod.json`, saat ini
`http://192.168.0.235:8090/monitoring-app/appcast.xml`).

Updater lama berbasis hash + `update.exe` **dihapus**. CS Admin lama pindah ke versi baru
satu kali lewat updater lamanya (bagian 9).

## 3. Alamat update

- `APPCAST_URL` adalah alamat lengkap `appcast.xml`:
  `https://greenvest.evergreensekuritas.co.id:29001/appcast/cs-admin/appcast.xml`.
- File rilis disimpan di **folder yang sama** dengan `appcast.xml`
  (`.../appcast/cs-admin/2.0.8_9/CSAdmin-2.0.8-win64.zip`).
- Alamat ini tertanam di aplikasi. Kalau alamat server mau dipindah, rilis dulu versi baru
  (dengan `APPCAST_URL` baru) ke alamat **lama**.
- Server login (Server Settings) **tidak** dipakai untuk update. Server login hanya untuk API
  CS Admin, dan diisi di halaman Login lewat tombol Server IP.

| Config | APPCAST_URL |
|---|---|
| `config/prod.json` | `https://greenvest.evergreensekuritas.co.id:29001/appcast/cs-admin/appcast.xml` (server asli EL, nginx, sertifikat valid) |
| `config/local.json` | `http://127.0.0.1:5500/cs-admin/appcast.xml` (server tiruan di PC sendiri) |
| `config/dev.json` | kosong (update mati) |

## 4. Jenis update

Ditentukan saat rilis (pertanyaan "Type" di `release_windows.bat`):

| Jenis | Di appcast | Perilaku |
|---|---|---|
| **Biasa** (1) | – | Kartu "Update available" di kanan bawah. User bisa **Update Now**, **Remind me later** (24 jam), atau **Skip this version** |
| **Penting** (2) | `sparkle:criticalUpdate` | Tidak bisa di-skip, terus diingatkan. Aplikasi tetap bisa dipakai |
| **Wajib** (3) | `sparkle:forcedUpdate` | Layar **"Update required"** menutup seluruh aplikasi (juga sebelum login) sampai update dipasang |

Penting dan Wajib bisa dibatasi untuk versi di bawah angka tertentu ("Only for versions
below"). Versi yang sudah lebih baru tidak terkena.

## 5. Kapan update dicek

```mermaid
flowchart TD
  A[CS Admin dibuka] --> B{APPCAST_URL diisi?}
  B -- tidak --> L[Login]
  B -- ya --> E[Cek appcast.xml\nmaks. 5 detik]
  E -- ada update Wajib --> H[Layar Update required]
  E -- tidak ada update Wajib --> L
  E -- server mati / timeout / 404 --> L
```

| Saat | Yang terjadi |
|---|---|
| **Splash** | Seperti di atas (`UpdateCubit.allowsStart`, sama dengan `allowsConnection` di OLT). Server update yang bermasalah **tidak pernah** mengunci user |
| **Halaman Login** | Kalau ada versi baru: label "Version x is available · Details" di bawah tombol Login |
| **Setelah login** | Cek pertama 2 menit setelah login, lalu setiap 60 menit. Update Biasa/Penting diunduh diam-diam di background |
| **Menu Updates (sidebar)** | Cek manual, hasilnya ditampilkan (up to date / ada update / gagal) |
| **Logout** | Cek berkala berhenti |

Update Wajib langsung diunduh, juga sebelum login. Update Biasa/Penting hanya diunduh
otomatis setelah login.

## 6. Download dan pemasangan

1. Zip diunduh ke `%TEMP%\cs_admin_update\<versi>\`. Ukurannya dicek terhadap `length`
   di appcast.
2. Tanda tangan zip dicek dengan kunci publik `assets/update/windows_update_pub.pem`
   (di dalam aplikasi, package `crypto` + `pointycastle`). Kalau tidak cocok, file
   dihapus dan user melihat pesan gagal.
3. User klik **Restart** (atau Update Now pada update Wajib):
   - Selagi masih terbuka, CS Admin mengekstrak **hanya file yang berubah** dari zip ke
     folder staging di drive yang sama (`%TEMP%\cs_admin_update_staging\payload`, atau
     `.cs_admin_update_staging` di dalam folder aplikasi jika beda drive) menggunakan
     package `archive`, sambil memverifikasi kelengkapan paket.
   - CS Admin membuka lock file eksklusif (`%TEMP%\cs_admin_update_<runId>.lock`), menulis
     `%TEMP%\cs_admin_apply_<runId>.cmd`, menjalankannya tersembunyi dengan `cmd.exe`
     (Win32 `CreateProcessW`), lalu melakukan pre-swap file `.exe`/`.dll` (rename versi
     lama ke `.update-old`) sebelum menutup diri secara instan lewat Win32
     `TerminateProcess` agar semua lock file langsung lepas. Password sesi tetap dihapus
     terlebih dahulu sebelum keluar.
   - Script mendeteksi aplikasi tertutup lewat lock file dalam hitungan milidetik,
     mengecek kelengkapan staging, lalu mem-backup setiap file lama yang akan ditimpa ke
     `.<runId>.update-old` sebelum memindahkan sisa file staging (`move /Y` dengan retry +
     fallback `robocopy`) tanpa me-rename folder aplikasi — jadi `csLog.csv` tetap aman
     dan tidak terblokir jika folder aplikasi sedang terbuka di Explorer/antivirus.
   - Setelah pemasangan, script memverifikasi bahwa `cs_admin.exe`, file wajib
     (`flutter_windows.dll`, `data\app.so`), dan seluruh file baru benar-benar ada. Jika
     gagal atau ada file hilang (misalnya dikarantina antivirus), semua backup
     `.update-old` otomatis dikembalikan dan file tambahan baru dihapus (rollback).
   - CS Admin dibuka lagi (versi baru, atau versi lama hasil rollback), lalu script
     membersihkan folder staging, backup `.update-old`, lock file, dan dirinya sendiri di
     background.
   Updater tidak memakai PowerShell, karena perintah tersembunyi dengan `-EncodedCommand` dan
   `-ExecutionPolicy Bypass` mudah dianggap berbahaya oleh antivirus. Versi lama yang sudah
   terpasang masih memakai updater PowerShell sampai diperbarui; PC yang memblokirnya perlu
   dipasang manual sekali.
4. Log pemasangan: `%TEMP%\cs_admin_update.log`. Log aplikasi memakai id
   `Updater::Appcast` (`LogId.updater`).

Syarat: folder aplikasi **harus bisa ditulis** user. Karena itu installer memasang CS
Admin di `%LOCALAPPDATA%\CSAdmin`, bukan di `C:\Program Files`.

## 7. Konfigurasi

File di `config/`, dipakai lewat `--dart-define-from-file`:

| File | Dipakai oleh | Isi |
|---|---|---|
| `config/prod.json` | `release_windows.bat` (build untuk user) | `APPCAST_URL` server update |
| `config/local.json` | VS Code: **el_csadmin (update test)** | `APPCAST_URL` server tiruan lokal, cek pertama 15 detik setelah login |
| `config/dev.json` | – | `APPCAST_URL` kosong |
| (tanpa config) | VS Code: **el_csadmin** (F5 biasa) | Update mati, menu Updates di sidebar tidak muncul |

Kunci yang dikenal (`lib/core/config/app_update_config.dart`):

| Kunci | Default | Arti |
|---|---|---|
| `APPCAST_URL` | kosong | Alamat lengkap `appcast.xml`. Kosong / bukan http(s) = update mati |
| `APPCAST_INITIAL_DELAY_SECONDS` | `120` | Jeda cek pertama setelah login |
| `APPCAST_CHECK_INTERVAL_MINUTES` | `60` | Interval cek setelah login (dibatasi 60–10080) |
| `APPCAST_REMIND_AFTER_HOURS` | `24` | Lama "Remind me later" |

Update juga mati kalau file kunci publik `assets/update/windows_update_pub.pem` tidak ada.

## 8. Sisi server

Satu server update (misalnya server appcast yang dipakai OLT dan Monitoring) menyediakan
folder statis yang bisa diunduh **tanpa login** dan bisa dijangkau dari **semua** PC CS:

```
/cs-admin/
├── appcast.xml
├── 2.0.8_9/
│   └── CSAdmin-2.0.8-win64.zip
└── 2.0.9_10/
    └── CSAdmin-2.0.9-win64.zip
```

- Kalau https, sertifikatnya harus valid. Sertifikat self-signed membuat cek update gagal.
- Upload bisa lewat HTTP PUT (`upload_release.bat`, Basic auth), WinSCP, atau SSH/scp.
- Upload zip **dulu**, baru `appcast.xml`, supaya user tidak melihat versi yang zip-nya belum ada.
- Script tambahan di server (kalau ada) tidak boleh membuat ulang `appcast.xml`: atribut
  `sparkle:ecdsaSignature` harus tetap ada.

## 9. Migrasi dari CS Admin lama

CS Admin lama (GetX) memakai updater lama: membandingkan hash file dengan server update
lama, lalu menyalin file yang berbeda. Updater lama itu tidak ada di CS Admin baru.

Jembatan (sekali saja):
1. Rilis CS Admin baru seperti biasa.
2. Upload **isi** zip rilis itu ke server update lama, menggantikan file CS Admin lama
   (tanpa `csLog.csv`, `update.log`, `testing.txt`).
3. CS Admin lama di PC user ter-update ke CS Admin baru lewat updater lamanya. Sejak itu
   CS Admin memakai appcast di `APPCAST_URL`.

Catatan:
- `appcast.xml` di server greenvest sudah berisi rilis tes 2.0.6–2.0.9 (semuanya Wajib).
  Versi CS Admin yang dirilis ke user harus **lebih besar dari semua versi di server**.
  Kalau lebih kecil, CS Admin baru langsung dipaksa update ke rilis tes itu.
- CS Admin hasil tes yang dibuild dengan `prod.json` lama mengecek server tiruan
  `http://192.168.0.234:5500/cs-admin/appcast.xml`, jadi tidak menerima update dari
  greenvest. Pasang ulang dengan `setup.exe` dari rilis yang dibuild dengan `prod.json` baru.

## 10. Merilis versi baru (ringkas)

Semua script ada di `E:\MyProject\CS_Admin\el_csadmin_Release`:

| Script | Fungsi |
|---|---|
| `release_windows.bat` | Build rilis (`config/prod.json`), salin runtime DLL dari `dll\`, zip, tanda tangan, cek ulang tanda tangan, tambah item ke `dist\appcast.xml` |
| `upload_release.bat` | Upload zip lalu `appcast.xml` (HTTP PUT). Default folder dari `APPCAST_URL` |
| `make_install_package.bat` | `setup.exe` (Inno Setup) dari versi terbaru, untuk user baru |
| `make_install_package_versi.bat` | `setup.exe` dari versi yang dipilih (juga versi lama di `_arsip*`) |
| `mock_server.bat` | Server update tiruan untuk tes (`--host 0.0.0.0` supaya PC lain bisa akses) |

Hal penting:
- Nomor versi `x.y.z+n` harus **lebih besar** dari rilis sebelumnya. Versi tidak bisa diturunkan.
- Seperti OLT, `release_windows.bat` menanyakan "Update server folder" dengan jawaban
  default dari folder `APPCAST_URL` (cukup Enter). `appcast.xml` terbaru diambil dari sana
  dulu, jadi riwayat versi aman walau merilis dari PC lain. Kalau `APPCAST_URL` kosong,
  tool memberi peringatan.
- Upload menolak kalau di server ada versi yang tidak ada di appcast lokal (kecuali `-Force`).
- Runtime Visual C++ (`msvcp140.dll`, `vcruntime140.dll`, `vcruntime140_1.dll`, dan lainnya)
  diambil dari folder `el_csadmin_Release\dll\` dan disalin ke samping `cs_admin.exe`
  sebelum di-zip, jadi ikut di zip, `setup.exe`, dan auto-update. Tool rilis **berhenti**
  kalau file wajibnya tidak ada atau versinya lebih lama dari compiler MSVC build
  (compiler 19.44 butuh DLL minimal 14.44). Lihat `PANDUAN_RILIS.txt` bagian J.
- Tool rilis ada di repo: `tool/release.dart`, `tool/appcast.dart`,
  `tool/mock_update_server.dart`, `tool/src/`.

### Kunci tanda tangan

- Privat: `.release_keys/ecdsa_priv.pem`. **Tidak di-commit** (ada di `.gitignore`).
  **Wajib di-backup.** Kalau hilang, CS Admin yang sudah terpasang tidak bisa menerima
  update lagi.
- Publik: `assets/update/windows_update_pub.pem`. Di-commit dan ikut masuk ke aplikasi.
- Dibuat otomatis oleh `release_windows.bat` saat pertama kali. Jangan membuat kunci baru
  kalau kunci lama hilang: pulihkan dari backup.

## 11. Struktur kode

```
lib/core/config/app_update_config.dart          konfigurasi (APPCAST_URL, interval)
lib/features/updater/
├── domain/
│   ├── appcast_url_rules.dart                  aturan http/https, folder dari APPCAST_URL
│   ├── entities/ (app_version, appcast_release)
│   ├── repositories/
│   │   ├── appcast_client.dart                 ambil appcast
│   │   └── update_preferences.dart             versi yang di-skip, remind later
│   └── services/update_installer.dart          download / launch / cleanup
├── data/
│   ├── appcast/ (appcast_format, release_notes_text)   parser + penulis appcast.xml
│   ├── appcast_client_impl.dart                Dio
│   ├── update_preferences_impl.dart            SessionService
│   └── windows/ (installer, signature verifier, ecdsa_p256, update_package,
│                scripts, hidden_process)
└── presentation/
    ├── bloc/update_cubit.dart, update_state.dart   jadwal cek, download, allowsStart
    ├── pages/updates_page.dart                 menu "Updates" di sidebar
    └── widgets/ (force gate, prompt card, header button, badge, details dialog,
                  login notice, notice listener)
lib/features/splash/presentation/pages/splash_screen.dart   cek di splash
lib/injector.dart (_setupUpdater)               wiring
```

Titik sambung ke aplikasi:
- `main.dart`: `UpdateForceGate` di `MaterialApp.builder`, jadi layar Update required menutup semua halaman.
- `splash_screen.dart`: `allowsStart()` (maks. 5 detik) sebelum membuka Login.
- `login_page.dart`: `UpdateLoginNotice` di bawah tombol Login.
- `main_layout.dart`: `loggedInChanged(true/false)`, tombol update di header, kartu prompt, halaman Updates.

## 12. Testing

- Unit test: `flutter test test/updater` (cubit, parser, aturan alamat, tool rilis,
  widget, script Windows).
- Tes manual dengan `mock_server.bat`:
  - di PC sendiri: jalankan dari VS Code dengan **el_csadmin (update test)**
    (`config/local.json`);
  - antar-PC: `mock_server.bat --host 0.0.0.0`, build rilis dengan config berisi
    `http://<IP PC rilis>:5500/cs-admin/appcast.xml` (bukan `prod.json`, yang mengarah ke
    server asli).
  Login tetap ke server login biasa, karena server tiruan hanya menyajikan file update.
  Jadi update Biasa, Penting, dan Wajib bisa dites semuanya.

## 13. Kalau ada masalah

| Gejala | Cek |
|---|---|
| Tidak pernah dapat update | Buka `APPCAST_URL` di browser PC user; versi baru harus lebih besar; build memakai `config/prod.json` yang benar; folder aplikasi bisa ditulis |
| Menu Updates tidak ada di sidebar | Build tanpa `APPCAST_URL` (misalnya F5 biasa). Pakai config **el_csadmin (update test)** |
| "Signature" / verify gagal | Zip tidak ditandatangani kunci yang benar, rusak saat upload, atau `appcast.xml` dibuat ulang oleh script lain |
| Update terunduh tapi tidak terpasang | `%TEMP%\cs_admin_update.log` |
| Rilis: "APPCAST_URL ... is empty" | Isi `APPCAST_URL` di config yang dipakai |
| Rilis berhenti: "Runtime DLLs older than the compiler" / "Missing in the dll folder" | Isi ulang `el_csadmin_Release\dll\` dari folder Redist Visual Studio terbaru |
| PC user: "MSVCP140.dll was not found" | Zip/setup.exe dibuat sebelum DLL ikut paket. Rilis ulang dengan `release_windows.bat` |
| Build gagal "Cannot open source file ... cpp_client_wrapper" | Huruf drive `E:\` vs `e:\` berbeda dari build sebelumnya. Jalankan build sekali lagi |
