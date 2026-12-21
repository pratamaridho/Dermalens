import nbformat as nbf
import os

nb = nbf.v4.new_notebook()

cells = []

# Section 1: Setup & Cek GPU
cells.append(nbf.v4.new_markdown_cell(
"""# 🎯 GlowScan AI — Training Model YOLOv8 (GAGS)
Notebook ini untuk:
1. Setup environment & cek GPU (WAJIB GPU)
2. Download dataset AcNowDataset (Balanced) dari Roboflow
3. Remap label `cyst` → `nodule` sesuai definisi GAGS
4. Audit distribusi kelas per split (train/valid/test)
5. Sanity check visual bounding box
6. Training YOLOv8 Nano
7. Evaluasi resmi (test set)
8. Export `best.pt` ke Google Drive

## 1. Setup & Cek GPU
**PENTING**: Pastikan Runtime > Change runtime type > GPU (T4) sebelum lanjut."""
))
cells.append(nbf.v4.new_code_cell(
"""from google.colab import drive
drive.mount('/content/drive')

!nvidia-smi

!pip install ultralytics roboflow"""
))

# Section 2: Download Dataset
cells.append(nbf.v4.new_markdown_cell(
"""## 2. Download Dataset
Kita akan mengunduh dataset AcNowDataset Balanced. Masukkan API Key Roboflow kamu saat diminta (menggunakan getpass agar rahasia)."""
))
cells.append(nbf.v4.new_code_cell(
"""import getpass
from roboflow import Roboflow
import os

print("Masukkan Roboflow API Key:")
api_key = getpass.getpass()

rf = Roboflow(api_key=api_key)
project = rf.workspace("acnowdataset-shwnp").project("updated-dataset-balanced")
dataset = project.version(1).download("yolov8")

DATASET_DIR = dataset.location
print(f"Dataset berhasil diunduh ke: {DATASET_DIR}")"""
))

# Section 3: Remap Label
cells.append(nbf.v4.new_markdown_cell(
"""## 3. Remap Label (Cyst → Nodule)
Sesuai rancangan metodologi GAGS, tingkat keparahan cyst dan nodule disamakan (Faktor 4). Kita akan menggabungkan anotasi cyst ke nodule agar YOLO fokus pada 4 kelas saja."""
))
cells.append(nbf.v4.new_code_cell(
"""import yaml
import glob

yaml_path = os.path.join(DATASET_DIR, 'data.yaml')
with open(yaml_path, 'r') as f:
    data = yaml.safe_load(f)

names_list = data['names']
if isinstance(names_list, dict):
    names_list = [names_list[i] for i in sorted(names_list.keys())]

print("Kelas awal:", names_list)

cyst_idx = names_list.index('cyst')
nodule_idx = names_list.index('nodule')

def get_new_idx(old_i):
    if old_i == cyst_idx:
        return nodule_idx if nodule_idx < cyst_idx else nodule_idx - 1
    elif old_i > cyst_idx:
        return old_i - 1
    return old_i

new_names = [n for i, n in enumerate(names_list) if i != cyst_idx]

changed_count = 0
for split in ['train', 'valid', 'test']:
    for txt_file in glob.glob(os.path.join(DATASET_DIR, split, 'labels', '*.txt')):
        with open(txt_file, 'r') as f:
            lines = f.readlines()
        
        new_lines = []
        for line in lines:
            parts = line.strip().split()
            if parts:
                parts[0] = str(get_new_idx(int(parts[0])))
                new_lines.append(" ".join(parts) + "\\n")
                
        with open(txt_file, 'w') as f:
            f.writelines(new_lines)
        changed_count += 1

print(f"Berhasil meremap {changed_count} file anotasi.")

data['names'] = new_names
data['nc'] = len(new_names)
with open(yaml_path, 'w') as f:
    yaml.safe_dump(data, f, sort_keys=False)

FINAL_CLASSES = new_names
print("Kelas final:", FINAL_CLASSES)"""
))

# Section 4: Audit Distribusi
cells.append(nbf.v4.new_markdown_cell(
"""## 4. Audit Distribusi Kelas
Memastikan tidak ada kelas yang terlewat dan mengecek rasio antar kelas di setiap split (train/valid/test)."""
))
cells.append(nbf.v4.new_code_cell(
"""import collections

for split in ['train', 'valid', 'test']:
    counts = collections.defaultdict(int)
    for txt_file in glob.glob(os.path.join(DATASET_DIR, split, 'labels', '*.txt')):
        with open(txt_file, 'r') as f:
            for line in f:
                parts = line.strip().split()
                if parts:
                    counts[int(parts[0])] += 1
    
    print(f"\\n--- Distribusi Kelas di {split.upper()} ---")
    for idx, name in enumerate(FINAL_CLASSES):
        print(f"{name}: {counts.get(idx, 0)} instances")"""
))

# Section 5: Sanity Check Visual
cells.append(nbf.v4.new_markdown_cell(
"""## 5. Sanity Check Visual Bounding Box
Mencetak beberapa gambar dari data latih beserta kotak bounding-nya untuk memastikan koordinat tidak rusak saat remapping."""
))
cells.append(nbf.v4.new_code_cell(
"""import random
import cv2
import matplotlib.pyplot as plt

CLASS_COLORS = {0: (255, 200, 0), 1: (255, 0, 0), 2: (0, 200, 0), 3: (0, 120, 255)}
train_img_dir = os.path.join(DATASET_DIR, 'train', 'images')
train_lbl_dir = os.path.join(DATASET_DIR, 'train', 'labels')
sample_files = random.sample(os.listdir(train_img_dir), 6)

fig, axes = plt.subplots(2, 3, figsize=(15, 10))
axes = axes.flatten()

for ax, fname in zip(axes, sample_files):
    img_path = os.path.join(train_img_dir, fname)
    lbl_path = os.path.join(train_lbl_dir, os.path.splitext(fname)[0] + '.txt')

    img = cv2.imread(img_path)
    img = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
    h, w = img.shape[:2]

    if os.path.exists(lbl_path):
        with open(lbl_path) as f:
            for line in f:
                parts = line.strip().split()
                if not parts:
                    continue
                cls_idx, xc, yc, bw, bh = int(parts[0]), *map(float, parts[1:5])
                x1 = int((xc - bw / 2) * w)
                y1 = int((yc - bh / 2) * h)
                x2 = int((xc + bw / 2) * w)
                y2 = int((yc + bh / 2) * h)
                color = CLASS_COLORS.get(cls_idx, (255, 255, 255))
                cv2.rectangle(img, (x1, y1), (x2, y2), color, 2)
                cv2.putText(img, FINAL_CLASSES[cls_idx], (x1, max(y1 - 5, 10)),
                            cv2.FONT_HERSHEY_SIMPLEX, 0.5, color, 2)

    ax.imshow(img)
    ax.set_title(fname, fontsize=9)
    ax.axis('off')

plt.tight_layout()
plt.show()"""
))

# Section 6: Training YOLOv8
cells.append(nbf.v4.new_markdown_cell(
"""## 6. Training YOLOv8 Nano
Memulai pelatihan model. Parameter augmentasi bawaan YOLO sudah aktif untuk membantu generalisasi."""
))
cells.append(nbf.v4.new_code_cell(
"""from ultralytics import YOLO

model = YOLO('yolov8n.pt') 

results = model.train(
    data=yaml_path,
    epochs=50,
    imgsz=640,
    batch=16,
    project="gags_yolo_training",
    name="run1",
    plots=True
)"""
))

# Section 7: Evaluasi Resmi
cells.append(nbf.v4.new_markdown_cell(
"""## 7. Evaluasi Resmi (Data Uji / Test Set)
Menjalankan validasi terhadap himpunan data uji untuk mendapatkan metrik mAP, Presisi, dan Recall untuk pelaporan Skripsi."""
))
cells.append(nbf.v4.new_code_cell(
"""metrics = model.val(data=yaml_path, split='test', project='gags_yolo_training', name='test_eval')

print("=" * 50)
print("RINGKASAN EVALUASI YOLOv8")
print("=" * 50)
print(f"mAP50    : {metrics.box.map50:.4f}")
print(f"mAP50-95 : {metrics.box.map:.4f}")
print(f"Precision: {metrics.box.mp:.4f}")
print(f"Recall   : {metrics.box.mr:.4f}")
print("=" * 50)
print("\\nMetrik per kelas:")
for i, cls_name in enumerate(FINAL_CLASSES):
    print(f"  {cls_name:<10} AP50={metrics.box.ap50[i]:.4f}  AP50-95={metrics.box.ap[i]:.4f}")

# Menampilkan grafik pendukung dari hasil evaluasi test set
from IPython.display import Image, display

test_eval_dir = str(metrics.save_dir)
for fname in ['confusion_matrix.png', 'PR_curve.png', 'F1_curve.png']:
    fpath = os.path.join(test_eval_dir, fname)
    if os.path.exists(fpath):
        print(f"\\n--- {fname} (test set) ---")
        display(Image(filename=fpath, width=700))"""
))

# Section 8: Export ke Google Drive
cells.append(nbf.v4.new_markdown_cell(
"""## 8. Export Model Terbaik ke Google Drive
Menyalin file `best.pt` ke folder penyimpanan utamamu (Drive) agar aman dan bisa langsung diunduh ke aplikasi backend Flutter."""
))
cells.append(nbf.v4.new_code_cell(
"""import shutil

train_run_dir = os.path.join("gags_yolo_training", "run1")
best_pt_path = os.path.join(train_run_dir, 'weights', 'best.pt')

# Buat folder backend di root Drive jika belum ada
drive_backend_dir = '/content/drive/MyDrive/Skripsi_Backend'
os.makedirs(drive_backend_dir, exist_ok=True)

dest_path = os.path.join(drive_backend_dir, 'best.pt')

shutil.copy(best_pt_path, dest_path)
print(f"Model berhasil disalin ke: {dest_path}")
print(f"Silakan download file tersebut dan letakkan di folder 'backend/' di komputermu.")

for fname in ['confusion_matrix.png', 'PR_curve.png', 'F1_curve.png']:
    src = os.path.join(test_eval_dir, fname)
    if os.path.exists(src):
        shutil.copy(src, os.path.join(drive_backend_dir, fname))
print("Grafik evaluasi test set juga sudah disalin ke Drive.")"""
))

nb['cells'] = cells

output_dir = "notebook"
if not os.path.exists(output_dir):
    os.makedirs(output_dir)

with open(os.path.join(output_dir, '04_Training_YOLO_GAGS_final.ipynb'), 'w', encoding='utf-8') as f:
    nbf.write(nb, f)
print("Notebook berhasil dibuat di model/notebook/04_Training_YOLO_GAGS_final.ipynb")
