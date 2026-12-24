# StealthxUI

Library UI Luau untuk sisi klien Roblox. Buat jendela dengan tab, pengaturan, pencarian, dialog, dan notifikasi dari satu `LocalScript`. Gunakan [versi satu file](dist/StealthxUI.luau) untuk memasang library atau [source modular](Module) untuk mengubah komponennya.

## Instalasi

Pilih salah satu cara berikut untuk memasang `ModuleScript` bernama `StealthxUI` di `ReplicatedStorage`. Semua versi memakai API yang sama.

| Cara | Langkah |
| --- | --- |
| Model Roblox Studio | Impor `StealthxUI.rbxmx` ke `ReplicatedStorage` dan pertahankan semua anak modul. Untuk membuat model dari repo, jalankan `python build.py --model`. |
| Satu file | Gunakan isi [dist/StealthxUI.luau](dist/StealthxUI.luau) sebagai source satu `ModuleScript` bernama `StealthxUI`. Jika editor membatasi panjang source, gunakan model. |
| Rojo | Petakan direktori `Module` ke `ReplicatedStorage.StealthxUI` dalam proyekmu. [default.project.json](default.project.json) memetakan library untuk build terpisah. |

Jalankan contoh berikut dari `StarterPlayer/StarterPlayerScripts` sebagai `LocalScript`. Tekan **Play** untuk menguji. **Right Ctrl** menampilkan atau menyembunyikan jendela. **Ctrl + K** membuka pencarian.

```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StealthxUI = require(ReplicatedStorage:WaitForChild("StealthxUI"))

local window = StealthxUI:CreateWindow({ Title = "Settings" })
local tab = window:AddTab("General", "settings")
local panel = tab:AddLeftSection("Appearance")

panel:AddToggle("glass", {
    Title = "Translucent panels",
    Default = true,
    Callback = function(enabled)
        window:SetAcrylic(enabled)
    end,
})

panel:AddButton("Reset", function()
    window.Flags.glass:Reset()
    window:TopNotify("Settings restored")
end)
```

[Demo lengkap](examples/Demo.client.luau) menghubungkan slider dengan progress bar, menggunakan dropdown untuk memilih pesan, dan membuat tab pengaturan ketika dibuka.

## Menggunakan API

Setiap jendela punya tabel `Flags` sendiri. Gunakan nama unik untuk kontrol yang menyimpan nilai. Misalnya, `panel:AddToggle("glass", ...)` mendaftarkan kontrol sebagai `window.Flags.glass`. Jika section memakai awalan `SavePrefix`, awalan itu menjadi bagian dari nama flag.

| Tujuan | Contoh |
| --- | --- |
| Mengubah nilai dan memicu callback | `window.Flags.glass:SetValue(false)` |
| Membaca nilai saat ini | `window.Flags.glass.Value` |
| Membuat section di kolom kanan | `tab:AddRightSection("Preview")` |
| Membuat section selebar tab | `tab:CreateSection("Display")` |
| Memilih tab | `window:SelectTab("General")` |
| Membuka pencarian | `window:OpenCommand()` |
| Menampilkan notifikasi | `window:TopNotify("Saved", 3)` |
| Menampilkan pengumuman lokal | `window:ShowAnnouncement({ Title = "News", Content = "Ready" })` |
| Menutup jendela dan melepas koneksi | `window:Unload()` |

### Tab yang dibuat saat dibuka

```luau
window:AddTab("Details", "list", function(page)
    local section = page:CreateSection("Display")
    section:AddSlider("opacity", {
        Title = "Transparency",
        Min = 0,
        Max = 0.85,
        Rounding = 2,
        Default = 0.28,
        Callback = function(value)
            window:SetAcrylicTransparency(value)
        end,
    })
end)
```

Callback dijalankan sekali setelah berhasil. Pencarian dan pemulihan profil juga bisa memicu pembuatan tab. Gunakan `PreloadTabs = true` pada `CreateWindow` untuk memuat tab bertahap sejak awal, atau panggil `window:LoadAllTabs()` sebelum membaca semua flag.

### Kontrol

| Kelompok | Metode pada section |
| --- | --- |
| Input | `AddButton`, `AddToggle`, `AddCheckbox`, `AddSlider`, `AddInput`, `AddTextarea`, `AddKeybind`, `AddColorPicker` |
| Pilihan | `AddDropdown`, `AddRadioGroup`, `AddToggleGroup`, `AddTabs`, `AddInputGroup` |
| Teks dan tata letak | `AddLabel`, `AddParagraph`, `AddDivider`, `AddSpacer`, `AddHStack`, `AddVStack`, `AddAccordion` |
| Data dan status | `AddTable`, `AddPagination`, `AddStat`, `AddStats`, `AddBadge`, `AddBadges`, `AddProgressBar`, `AddAlert`, `AddEmpty`, `AddSkeleton` |
| Media | `AddImage`, `AddCodeView`, `AddViewport` |

Tipe dan opsi tiap kontrol ada di [Module/Controls](Module/Controls). Contoh pemanggilan semua kelompok tersedia di [tests/integration.luau](tests/integration.luau).

### Ikon dan aset

Pakai nama bawaan seperti `home`, `settings`, atau `star`, atau berikan ID aset Roblox. Untuk menambahkan ikon bernama, panggil `StealthxUI.Icons.Register("inventory", assetId)` sebelum membangun UI. Lihat daftar simbol di [Assets.luau](Module/Core/Assets.luau). Nama yang tidak dikenali tampil sebagai titik.

### Perubahan dari versi 2

- Versi 3 memakai modul lokal. Hapus loader lama dan semua opsi layanan chat dari script pemanggil.
- `window:AddChatTab()` menyediakan tampilan pesan lokal. Gunakan `OnSend(text, tab)`, `OnFetch(tab)`, dan `tab:AddMessage({ Text = "Hello" })`. Tombol refresh memanggil `OnFetch`. Tidak ada transport atau polling pesan bawaan.
- Ikon memakai simbol teks atau aset terdaftar. `bgAnimated` dan `logoAnimated` memakai tween lokal. Gunakan `BackgroundImage` dengan ID aset untuk memilih gambar sendiri.
- Jendela ditempatkan di `PlayerGui`. Secara default, jendela baru mengganti jendela dengan `Key` yang sama. Bila `Key` tidak diberikan, judul menjadi kunci. Gunakan `Singleton = false` untuk mengizinkan beberapa jendela.

## Jaringan dan penyimpanan

Memuat library dan menjalankan demo tidak memerlukan server aplikasi, kunci API, atau izin HTTP. Roblox tetap memuat font, gambar, dan thumbnail melalui layanan asetnya. `User = { Anonymous = true }` menyembunyikan nama dan melewati permintaan thumbnail pemain.

- Untuk tampilan lokal gunakan `ShowAnnouncement`. Pengambilan JSON berkala hanya berjalan dengan URL yang kamu berikan melalui `StartAnnouncements(url)` atau `AnnouncePopup = true` bersama `AnnouncementUrl`.
- Pengambilan URL eksternal, cache file, profil di disk, dan clipboard bergantung pada kemampuan host. Pada `LocalScript` standar gunakan aset Roblox. Nilai kontrol tersimpan di memori selama jendela aktif.
- `BuildConfigSection` menyembunyikan pengelolaan profil saat akses file tidak tersedia. Di host yang mendukungnya, gunakan `SaveConfig(name)`, `LoadConfig(name)`, atau `LoadAutoloadConfig()` setelah mendaftarkan tab.

## Pengembangan

| Lokasi | Fungsi |
| --- | --- |
| [Module/init.luau](Module/init.luau) | API publik dan daftar jendela aktif |
| [Module/Core](Module/Core) | Pembuatan elemen, aset, input, dialog, penyimpanan, dan terjemahan |
| [Module/Window](Module/Window) | Siklus hidup jendela, tab, header, pencarian, dan profil |
| [Module/Controls](Module/Controls) | Kontrol per komponen dan registrasi melalui `Section.luau` |
| [build.py](build.py) | Menggabungkan modul sesuai urutan dependensi |
| [tests](tests) | Simulasi layanan Roblox, pengujian API, dan demo |

Build memakai Python 3.9+ dan pustaka standar. Jalankan dari root repo.

```sh
python build.py
python build.py --check
python tests/run.py --static
```

Untuk menghasilkan model Studio, jalankan `python build.py --model`. Periksa kedua output dengan `python build.py --model --check`. Model dihasilkan di `dist/` dan diabaikan oleh Git.

Tes perilaku memerlukan Luau CLI pada `PATH` atau lokasi executable di variabel lingkungan `LUAU`.

```sh
python tests/run.py
```

Tes menjalankan source modular dan bundle secara terpisah dengan simulasi lokal. Sebelum merilis, buka demo di Studio dan periksa tata letak desktop dan ponsel, input sentuh, ikon, serta animasi.

### Kontribusi

Edit source di `Module/`. Untuk kontrol baru, ikuti [Button.luau](Module/Controls/Button.luau) dan daftarkan di [Section.luau](Module/Controls/Section.luau). Tulis import statis di awal file dalam bentuk `local Button = require(script.Parent.Button)`. Builder memeriksa dependensi yang hilang, siklus, dan file yang belum terhubung.

Tambahkan tes perilaku, format source dengan `stylua Module examples tests`, lalu jalankan build dan tes. Sertakan hasil build satu file dalam perubahan agar pengguna bisa langsung memakainya.

## Lisensi

Kode StealthxUI dirilis di bawah [Lisensi MIT](LICENSE). Aset Roblox yang dirujuk melalui ID tetap mengikuti izin pemilik masing-masing.
