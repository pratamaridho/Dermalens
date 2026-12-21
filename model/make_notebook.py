import nbformat as nbf
import os

nb = nbf.v4.new_notebook()

# Constraint: tidak boleh banyak banyak #, hanya dalam satu kalimat natural.

cell_1_markdown = "Install dependency dan import library yang dibutuhin buat jalanin pipeline YOLO."
cell_1_code = """!pip install ultralytics roboflow
from roboflow import Roboflow
from ultralytics import YOLO
import os
import glob
import yaml"""

cell_2_markdown = "Tarik dataset AcNowDataset yang versi balanced langsung dari roboflow biar gampang."
cell_2_code = """rf = Roboflow(api_key="YOUR_ROBOFLOW_API_KEY_HERE")
project = rf.workspace("acnowdataset-shwnp").project("updated-dataset-balanced")
dataset = project.version(1).download("yolov8")"""

cell_3_markdown = "Gabungin kelas cyst ke nodule karena di aturan GAGS itu diitung sama parahnya."
cell_3_code = """yaml_path = f"{dataset.location}/data.yaml"
with open(yaml_path, 'r') as f:
    data = yaml.safe_load(f)

names_list = data['names']
cyst_idx = names_list.index('cyst')
nodule_idx = names_list.index('nodule')

def get_new_idx(old_i):
    if old_i == cyst_idx:
        return nodule_idx if nodule_idx < cyst_idx else nodule_idx - 1
    elif old_i > cyst_idx:
        return old_i - 1
    return old_i

new_names = [n for i, n in enumerate(names_list) if i != cyst_idx]

for split in ['train', 'valid', 'test']:
    for txt_file in glob.glob(f"{dataset.location}/{split}/labels/*.txt"):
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

data['names'] = new_names
data['nc'] = len(new_names)
with open(yaml_path, 'w') as f:
    yaml.safe_dump(data, f, sort_keys=False)"""

cell_4_markdown = "Mulai training YOLOv8 pake dataset yang udah diremap tadi."
cell_4_code = """model = YOLO("yolov8n.pt")

results = model.train(
    data=yaml_path,
    epochs=50,
    imgsz=640,
    batch=16,
    project="gags_training",
    name="run1",
    plots=True
)"""

cell_5_markdown = "Tampilin matrix evaluasi buat ngecek seberapa akurat deteksinya per kelas."
cell_5_code = """from IPython.display import Image
Image(filename='gags_training/run1/confusion_matrix.png')"""

nb['cells'] = [
    nbf.v4.new_markdown_cell(cell_1_markdown),
    nbf.v4.new_code_cell(cell_1_code),
    nbf.v4.new_markdown_cell(cell_2_markdown),
    nbf.v4.new_code_cell(cell_2_code),
    nbf.v4.new_markdown_cell(cell_3_markdown),
    nbf.v4.new_code_cell(cell_3_code),
    nbf.v4.new_markdown_cell(cell_4_markdown),
    nbf.v4.new_code_cell(cell_4_code),
    nbf.v4.new_markdown_cell(cell_5_markdown),
    nbf.v4.new_code_cell(cell_5_code)
]

output_dir = "notebook"
if not os.path.exists(output_dir):
    os.makedirs(output_dir)

with open(os.path.join(output_dir, 'training_yolo_gags.ipynb'), 'w') as f:
    nbf.write(nb, f)
