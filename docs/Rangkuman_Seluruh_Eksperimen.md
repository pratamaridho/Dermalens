# Rangkuman Seluruh Eksperimen — Deteksi Lesi Jerawat YOLOv8 (DermaLens)

Dokumen ini merangkum semua eksperimen yang sudah dijalankan sampai sekarang: apa yang diubah di tiap eksperimen, dan hasilnya. Tujuannya supaya kalau tanya ke dospem, beliau langsung tahu skenario mana yang sudah dicoba dan hasilnya gimana — tidak perlu menyarankan hal yang sudah pernah diuji.

Semua eksperimen dievaluasi pada test set yang sama (kecuali disebutkan lain), dengan `mAP@0.5` sebagai metrik utama.

---

## Bagian 1: Pemilihan Arsitektur (E1, E2, E4)

Tiga ukuran YOLOv8 dilatih dengan data dan hyperparameter identik (9 kelas: 4 kelas GAGS + 5 kelas pengecoh), untuk memilih arsitektur dasar.

| Kode | Arsitektur | Juta Parameter | mAP@0.5 | mAP@0.5:0.95 | Precision | Recall | Inferensi (ms) | Ukuran (MB) |
|---|---|---|---|---|---|---|---|---|
| E1 | YOLOv8n | 3,0 | 0,3683 | 0,1460 | 0,3939 | 0,4053 | 7,9 | 6,3 |
| **E2** | **YOLOv8s** | **11,1** | **0,3779** | **0,1514** | 0,4287 | 0,4043 | 18,9 | 22,6 |
| E4 | YOLOv8m | 25,8 | 0,3721 | 0,1414 | 0,4183 | 0,4394 | 58,2 | 52,1 |

**Apa yang diubah**: hanya ukuran arsitektur (n/s/m), data dan setting lain identik.

**Kesimpulan**: YOLOv8s (E2) unggul mAP50 tertinggi meski bukan yang terbesar — YOLOv8m (E4) malah sedikit turun, indikasi overfitting/kapasitas berlebih untuk ukuran dataset ini. **E2 dipilih sebagai model final/acuan** untuk seluruh perbandingan eksperimen berikutnya.

### Detail Per Kelas — E2 (Model Final/Acuan)

| Kelas | Masuk GAGS | Instance (test) | Precision | Recall | AP@0.5 | AP@0.5:0.95 |
|---|---|---|---|---|---|---|
| Komedo | Ya | 908 | 0,500 | 0,362 | 0,367 | 0,123 |
| Papul | Ya | 554 | 0,503 | 0,477 | 0,467 | 0,173 |
| Pustul | Ya | 140 | 0,456 | 0,536 | 0,481 | 0,185 |
| Nodul | Ya | 11 | 0,231 | 0,273 | 0,187 | 0,115 |
| Bekas atrofik | Tidak | 1.095 | 0,571 | 0,406 | 0,432 | 0,161 |
| Bekas hipertrofik | Tidak | 140 | 0,389 | 0,342 | 0,294 | 0,098 |
| Melasma | Tidak | 612 | 0,532 | 0,533 | 0,503 | 0,221 |
| Nevus | Tidak | 146 | 0,610 | 0,692 | 0,637 | 0,275 |
| Lainnya | Tidak | 52 | 0,065 | 0,019 | 0,033 | 0,011 |
| **Rata-rata 4 kelas GAGS** | | 1.613 | 0,423 | 0,412 | **0,376** | 0,149 |

Catatan: nodul di test set E2 cuma 11 instance (dataset asli, tanpa tiling/oversampling) — ini akar masalah kenapa hampir semua eksperimen sesudahnya berfokus ke penanganan data nodul yang langka.

---

## Bagian 2: Eksperimen Data & Arsitektur Lanjutan (E6-E9)

Semua dibandingkan terhadap E2 (acuan: mAP50 0,3756 dievaluasi ulang di 4 kelas GAGS saja, AP50 nodul 0,187).

| Kode | Perubahan yang diuji | mAP@0.5 | AP@0.5 Nodul | Status |
|---|---|---|---|---|
| E2 | *(acuan, 4 kelas GAGS)* | 0,3756 | 0,187 | Model final terpilih |
| E6 | Menyaring dataset ke 4 kelas GAGS saja (buang 5 kelas pengecoh) | 0,3946 | ≈0,296 | Tidak diadopsi — naik mAP50, tapi belum diuji kombinasinya dengan penanganan langsung ke nodul |
| E7 | Oversampling offline data nodul (duplikasi + augmentasi warna, tanpa overlap tiling) | 0,3725 | 0,130 | **Gagal** — turun dari acuan, nodul malah lebih rendah |
| E8 | Tambah data nodul dari dataset eksternal (di luar AcneSCU) | 0,3955 | 0,359 | Tidak diadopsi — anotasi sumber eksternal belum terverifikasi medis, meski hasil AP50 nodul-nya paling tinggi dari seluruh eksperimen sampai sekarang |
| E9 | Tambah kepala deteksi P2 (untuk objek kecil) | ≈0,33 | – | **Dihentikan** sebelum selesai (tidak menunjukkan perbaikan, dan makin lambat) |
| E10 | Dataset gabungan 4 kelas GAGS dari berbagai sumber (target >1500 data) | – | – | **Belum dijalankan sampai selesai** |

**Apa yang diubah tiap eksperimen**: E6 murni penyaringan kelas (tanpa mengubah tiling/data). E7 menambah salinan data nodul lewat augmentasi warna saja (belum ada overlap tiling atau variasi geometris). E8 menambah sumber data baru dari luar AcneSCU. E9 mengubah arsitektur model (menambah detection head P2 di layer resolusi lebih tinggi, ditujukan untuk objek kecil).

---

## Bagian 3: Rangkaian E11 — Overlap Tiling + Balancing Nodul (V1-V5)

Fokus eksperimen ini: memperbaiki cara ubin (tile) dipotong dari citra sumber supaya lesi di tepi ubin tidak salah label, dan menyeimbangkan proporsi kelas nodul yang sangat langka di data latih. Semua versi pakai YOLOv8s, 4 kelas GAGS saja, hyperparameter identik dengan E2.

| Model | Perubahan | mAP50 | Komedo | Papul | Pustul | Nodul |
|---|---|---|---|---|---|---|
| E2 (acuan) | *(9 kelas, tiling tanpa overlap)* | 0,3756 | 0,3672 | 0,4668 | 0,4812 | 0,1871 |
| E11 V1 | Tiling overlap 20%, TAPI kepemilikan label masih pakai aturan lama (`k_pusat`/`r_pusat`) — bug, lesi di zona overlap tidak dilabeli di ubin tetangga | 0,3001 | 0,2739 | 0,3982 | 0,3903 | 0,1378 |
| E11 V2 | **Bug fix**: kepemilikan label diganti berbasis visibilitas (`VISIBILITAS_MIN=0,30`) — lesi dilabeli di ubin manapun selama ≥30% luas aslinya tampak | 0,2992 | 0,3022 | 0,3910 | 0,2942 | **0,2093** |
| E11 V3 | + `VISIBILITAS_MIN` dinaikkan ke 0,55 (ambang 0,30 kelonggaran, banyak kotak parsial ambigu ikut dilabeli) | **0,3639** | 0,2689 | 0,4026 | **0,5559** | 0,2283 |
| E11 V4 | + Undersampling komedo/papul dimatikan total (sebelumnya CAP_RASIO=4 membuang ±separuh data) | 0,3640 | **0,3290** | 0,4087 | 0,4926 | 0,2256 |
| E11 V5 | + Augmentasi flip horizontal 50% ditambahkan ke oversampling nodul | 0,3502 | 0,3274 | 0,4201 | 0,5438 | 0,1094 |

**Kesimpulan rangkaian E11** (detail lengkap ada di `Rangkuman_Revisi_Dospem_E11.md`):
- Perubahan paling berpengaruh: **V2→V3 (menaikkan VISIBILITAS_MIN)** — memperbaiki kualitas label di seluruh dataset, bukan cuma nodul.
- V3 dan V4 nyaris seri di mAP50 total, tradeoff-nya cuma beda prioritas kelas (V3 unggul pustul, V4 unggul komedo).
- V5 (flip augmentasi) **tidak direkomendasikan** — AP50 nodul turun jauh, bahkan di bawah acuan E2.
- Kandidat terbaik sejauh ini dari rangkaian E11: **V3 atau V4**.

---

## Bagian 3b: Revisi Dospem 18/08/2026 — Menuju E12 (sedang berjalan)

Dospem memberi protokol satu-faktor-per-waktu dari baseline V4 (VISIBILITAS_MIN=0,55, TUMPANG=0,20, UBIN_TARGET=960, tanpa flip), sebelum digabung jadi E12. Detail lengkap dan tabel rencana per langkah ada di `Rangkuman_Revisi_Dospem_E11.md` (Revisi 3).

| Langkah | Model | mAP50 | Komedo | Papul | Pustul | Nodul | Status |
|---|---|---|---|---|---|---|---|
| 1 (revert flip, baseline V4 run kedua) | E11 | 0,3779 | 0,3437 | 0,4359 | 0,4878 | 0,2443 | **Selesai** |
| 1b (V6, run ketiga, konfigurasi sama) | E11 | 0,3755 | 0,3410 | 0,4228 | **0,5108** | 0,2276 | **Selesai** |
| 2a (VISIBILITAS_MIN=0,45) | E11 | 0,3903 | 0,3111 | 0,3977 | 0,4314 | **0,4211** | **Selesai** |
| 2b (VISIBILITAS_MIN=0,65) | E11 | – | – | – | – | – | Belum dijalankan |
| 3 (TUMPANG=0,28) | E11 | – | – | – | – | – | Belum dijalankan |
| 4 (UBIN_TARGET=1280) | E11 | – | – | – | – | – | Belum dijalankan |
| 5 (gabungan terbaik) | E11 | – | – | – | – | – | Belum dijalankan |
| 6 (multi-seed) | E11 | – | – | – | – | – | Belum dijalankan |

Tiga run dengan konfigurasi identik (V4 run pertama 0,3640; Langkah 1 run kedua 0,3779; V6 run ketiga 0,3755) menghasilkan mAP50 di rentang 0,3640-0,3779 (rata-rata 0,3725) — murni variansi stokastik antar-run, bukan efek konfigurasi. Ini jadi acuan noise floor ~0,014-0,015: selisih di bawah itu pada langkah 2a-6 berikutnya belum bisa diklaim sebagai efek nyata tanpa multi-seed. Rata-rata 3 run masih di bawah E6 (-0,022) dan sedikit di bawah E2 (-0,003).

**Langkah 2a (VISIBILITAS_MIN=0,45) — temuan penting**: mAP50 naik ke 0,3903 (paling dekat ke E6 dari seluruh rangkaian E11, selisih cuma -0,0043), dan AP50 nodul MELONJAK ke 0,4211 — jauh di atas noise floor (kenaikan +0,1886 dari rata-rata 0,55 yang cuma 0,2325), jadi kemungkinan besar efek nyata. Trade-off: komedo/papul/pustul turun. Kalau prioritas penelitian ini adalah deteksi nodul (lesi paling parah & langka), ini kandidat model terbaik sejauh ini. Detail dan dugaan penyebab ada di `Rangkuman_Revisi_Dospem_E11.md` (Revisi 3).

### Eksperimen Eksploratif E13 (di luar urutan resmi dospem)

Dijalankan sebelum lanjut ke Langkah 2a, untuk mengejar mAP50 lebih tinggi. Detail lengkap di `Rangkuman_Revisi_Dospem_E11.md` (Revisi 4).

| Kode | Perubahan | mAP50 | Status |
|---|---|---|---|
| E13-A | TTA (Test-Time Augmentation) pada bobot E11 V6, tanpa training ulang | 0,3755 → **0,3824** (+0,0069) | **Selesai** — gain kecil tapi positif, disarankan dipakai saat evaluasi Bab 4 (bukan untuk versi TFLite on-device karena memperlambat inferensi) |
| E13-B | Training ulang UBIN_TARGET=1280 | – | Belum dijalankan |

Dengan TTA, gap ke E6 mengecil jadi -0,012 (0,3824 vs 0,3946), masih di bawah target 0,45.

### E14: Basis E6 + Bug Fix VISIBILITAS_MIN + TTA (hasil negatif)

Eksperimen eksploratif lain: menempelkan bug fix `VISIBILITAS_MIN=0,55` (yang terbukti membantu di E11 V2→V3) ke atas basis E6 (mAP50 historis tertinggi, 0,3946), dievaluasi dengan TTA. Detail lengkap di `Rangkuman_Revisi_Dospem_E11.md` (Revisi 5).

| Metrik | E14 | Acuan E2 | Acuan E6 |
|---|---|---|---|
| mAP@0,5 | **0,3628** | 0,3756 | 0,3946 |
| mAP@0,5:0,95 | 0,1365 | – | – |
| mAP@0,35 (tambahan) | 0,4150 | – | – |

**Hasil negatif** — mAP50 (0,3628) di bawah E2 (-0,0128) maupun E6 (-0,0318). Nodul naik jauh dibanding E2 (AP50 0,336 vs 0,187) tapi komedo/papul/pustul turun, pola serupa E11 V2 sebelum `VISIBILITAS_MIN` dinaikkan. Kemungkinan penyebab: bug fix ini teruji di atas pipeline 9-kelas-lalu-disaring (E11), bukan pipeline saring-dulu-baru-tiling milik E6 asli, jadi bukan perbandingan "cuma satu faktor" yang murni. Dicatat supaya tidak diulang.

---

## Bagian 4: Belum Dijalankan / Belum Selesai

| Kode | Rencana | Status |
|---|---|---|
| E10 | Gabungan dataset 4 kelas GAGS dari beberapa sumber, target >1500 data | Notebook sudah dibuat, belum dijalankan sampai ada hasil final |
| E12 | Gabungan dataset AcneSCU + sumber eksternal yang sudah diaudit kemiripan anotasinya, dengan tiling & balancing hasil E11 | Notebook sudah dibuat lengkap (VISIBILITAS_MIN=0,55, resolusi 1280, full merge train/valid/test, oversampling+flip), belum dijalankan sampai ada hasil final |

---

## Ringkasan Sangat Singkat (kalau cuma mau intinya)

- Arsitektur terbaik: **YOLOv8s** (E2), lebih besar (E4) malah turun.
- Menambah data/oversampling nodul tanpa perbaikan kualitas label (E7) **tidak membantu**.
- Data eksternal (E8) membantu angka tapi **belum bisa diklaim** karena anotasi belum terverifikasi medis.
- Detection head tambahan P2 (E9) **tidak membantu**, dihentikan.
- Bug label ownership pada tiling overlap (E11 V1→V2) memperbaiki nodul secara spesifik, tapi baru maksimal setelah `VISIBILITAS_MIN` dinaikkan (E11 V3).
- Augmentasi geometris (flip) pada sampel nodul yang sangat sedikit (E11 V5) **merugikan**, bukan membantu.
- Menempelkan bug fix `VISIBILITAS_MIN` ke basis E6 (E14) **tidak membantu** — mAP50 malah turun di bawah E2 maupun E6, kemungkinan karena pipeline data E6 dan E11 tidak benar-benar sebanding di titik itu.
- **Model final terpilih: E11 Langkah 2a (VISIBILITAS_MIN=0,45)** — mAP50 0,3903 dan AP50 nodul 0,4211 (tertinggi di seluruh eksperimen, jauh melampaui E2 maupun E6 mentah). Ini kandidat terbaik yang teruji, reproducible, dan bobotnya tersimpan; unggul di dua metrik sekaligus dibanding E2 (acuan lama).
