# DermaLens — Deteksi Lesi Jerawat dan Penilaian Keparahan GAGS

Proyek skripsi: aplikasi mobile Flutter yang mendeteksi lesi jerawat pada citra
wajah memakai **YOLOv8** yang berjalan **on-device** lewat TensorFlow Lite, lalu
menghitung skor keparahan berdasarkan kerangka **Global Acne Grading System (GAGS)**.

Penulis: Muhammad Ridho Pratama — Prodi Informatika.

---

## Ringkasan Penelitian

| Aspek | Keterangan |
|---|---|
| Tugas | Deteksi objek tingkat lesi (bukan klasifikasi seluruh gambar) |
| Model | YOLOv8 (dibandingkan varian n / s / m) |
| Dataset | AcneSCU, 217 citra wajah, anotasi 6 dokter kulit, lisensi CC BY 4.0 |
| Jumlah kelas | 9 kelas (4 masuk perhitungan GAGS + 5 kelas pengecoh) |
| Resolusi masukan | 960 x 960 piksel |
| Model final | E2 — YOLOv8s, seed 42, mAP@0.5 0,3779 (9 kelas) / 0,3756 (4 kelas GAGS) |
| Penilaian keparahan | GAGS face-only, lima zona, skor maksimal 32 |
| Deployment | TFLite di dalam aplikasi Flutter, tanpa server |

### Sembilan kelas

Masuk perhitungan GAGS (dengan severity grade):

| Indeks | Kelas | Grade |
|---|---|---|
| 0 | komedo | 1 |
| 1 | papul | 2 |
| 2 | pustul | 3 |
| 3 | nodul | 4 |

Kelas pengecoh (dilatih agar tidak tertukar dengan lesi aktif, tetapi diabaikan saat
menghitung skor): bekas atrofik, bekas hipertrofik, melasma, nevus, lainnya.

### Lima zona wajah dan local factor

Dahi (2), pipi kanan (2), pipi kiri (2), hidung (1), dagu (1). Skor tiap zona diambil
dari **jenis lesi terberat** yang ditemukan di zona itu, bukan dari jumlah lesinya.

---

## Struktur Folder

```
dermalens/
├── app/              ← aplikasi Flutter (inferensi TFLite on-device)
├── backend/          ← API FastAPI opsional (YOLOv8 + MediaPipe Face Landmarker)
├── model/
│   ├── notebook/     ← notebook eksperimen (dijalankan di Kaggle)
│   └── *.py          ← skrip unduh dataset, remap label, dan pelatihan
└── docs/Rangkuman_Seluruh_Eksperimen.md   ← rekap semua eksperimen E1-E15
```

Bobot model (`.pt`, `.onnx`, `.tflite`) dan dataset tidak disertakan di repositori
ini karena ukurannya besar.

---

## Alur Kerja Eksperimen

Seluruh pelatihan dijalankan di **Kaggle Notebooks** (GPU Tesla T4), bukan di lokal.
Urutan tiap notebook eksperimen selalu sama:

1. Unduh dataset AcneSCU dari Roboflow (versi yang sudah di-fork, tanpa augmentasi).
2. Satukan `open comedo` + `closed comedo` jadi satu kelas komedo (10 kelas → 9 kelas).
3. Konversi anotasi poligon segmentasi menjadi bounding box.
4. Potong tiap citra jadi ubin ±960 piksel, buang ubin tanpa lesi.
5. Bagi data **per gambar sumber** (bukan per berkas) dengan rasio 70/15/15,
   lalu verifikasi tidak ada gambar sumber yang ubinnya tersebar ke dua subset.
6. Latih YOLOv8 dengan hyperparameter tetap dari `konfig.json`.
7. Evaluasi pada test set, laporkan mAP@0.5 atas 9 kelas dan atas 4 kelas GAGS.

Langkah 5 adalah yang paling menentukan keabsahan hasil. Kalau ubin dari satu foto
tersebar ke train dan test sekaligus, angka mAP-nya akan terlihat jauh lebih tinggi
daripada kemampuan model yang sebenarnya.

---

## Catatan Eksperimen

Rekap lengkap ada di `Rangkuman_Seluruh_Eksperimen.md`. Ringkas:

- **E1 / E2 / E4** — perbandingan YOLOv8n / s / m dengan setting identik. E2 (Small)
  dipilih sebagai model final.
- **E6-E9** — empat upaya memperbaiki kelas nodul (saring kelas, oversampling offline,
  data eksternal, kepala deteksi P2). Tidak ada yang diadopsi.
- **E11 (V1-V6, Langkah 1-2a)** — perbaikan kepemilikan label pada ubin tumpang tindih
  (`VISIBILITAS_MIN`) atas saran dospem. Langkah 2a memberi AP nodul tertinggi.
- **E13 / E14** — eksperimen eksploratif (TTA, basis E6 + bug fix). E14 hasil negatif.
- **E15** — sembilan kelas + perbaikan E11 + multi-seed. **Belum dijalankan.**

---

## Cara Menjalankan

**Aplikasi Flutter**

1. Latih atau ekspor model YOLOv8s ke TFLite (notebook E2), lalu simpan sebagai
   `app/assets/models/dermalens_model.tflite`.
2. Dari folder `app/`, jalankan `flutter pub get` lalu `flutter run`.
   Folder platform lain (iOS, web, desktop) dapat dibuat ulang dengan `flutter create .`.

**Backend opsional (FastAPI)**

```bash
cd backend
pip install -r requirements.txt
# letakkan best_v11.pt dan face_landmarker.task di folder ini
uvicorn app:app --reload
```

**Eksperimen model**: buka notebook di `model/notebook/` pada Kaggle (GPU), lalu
tambahkan secret `ROBOFLOW_API_KEY` untuk mengunduh dataset.

---

## Keterbatasan

- **Akurasi masih terbatas.** mAP@0.5 model final 0,3779 pada 9 kelas, jadi masih ada lesi yang terlewat atau salah dikenali.
- **Dataset kecil.** Hanya 217 citra wajah, sehingga hasil pada kondisi foto lain belum tentu sama.
- **Kelas nodul belum teratasi.** Empat upaya perbaikan (E6-E9) tidak ada yang diadopsi.
- **Angka berasal dari satu seed.** Eksperimen multi-seed (E15) belum dijalankan.
- **GAGS hanya untuk wajah.** Skor dihitung dari lima zona wajah, tanpa dada dan punggung.

---

## Sumber Dataset

AcneSCU, lisensi CC BY 4.0, dengan anotasi dari enam dokter kulit. Gambar dataset
tidak disertakan di repositori ini.

---

## Disclaimer

Aplikasi ini adalah alat bantu skrining mandiri, **bukan alat diagnosis medis**.
Hasilnya tidak menggantikan pemeriksaan oleh dokter spesialis kulit.
