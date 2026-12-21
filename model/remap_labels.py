import os
import yaml
import glob

def remap_dataset(dataset_dir):
    yaml_path = os.path.join(dataset_dir, 'data.yaml')
    if not os.path.exists(yaml_path):
        print(f"data.yaml tidak ditemukan di {yaml_path}")
        return

    with open(yaml_path, 'r') as f:
        data = yaml.safe_load(f)

    names = data.get('names', [])
    if isinstance(names, dict):
        # Kalau formatnya {0: 'comedone', 1: 'cyst', ...}
        names_list = [names[i] for i in sorted(names.keys())]
    else:
        names_list = names

    print(f"Original classes: {names_list}")

    if 'cyst' not in names_list or 'nodule' not in names_list:
        print("Kelas 'cyst' atau 'nodule' tidak ditemukan. Pastikan dataset memiliki kelas ini.")
        return

    cyst_idx = names_list.index('cyst')
    nodule_idx = names_list.index('nodule')

    print(f"Mapping cyst (index {cyst_idx}) -> nodule (index {nodule_idx})")

    def get_new_index(old_i):
        if old_i == cyst_idx:
            return nodule_idx if nodule_idx < cyst_idx else nodule_idx - 1
        elif old_i > cyst_idx:
            return old_i - 1
        else:
            return old_i

    # Hapus cyst dari daftar nama
    new_names = [n for i, n in enumerate(names_list) if i != cyst_idx]
    print(f"New classes: {new_names}")

    # Update file TXT
    label_files = []
    for split in ['train', 'valid', 'test']:
        split_dir = os.path.join(dataset_dir, split, 'labels')
        if os.path.exists(split_dir):
            label_files.extend(glob.glob(os.path.join(split_dir, '*.txt')))

    changed_files = 0
    for txt_file in label_files:
        with open(txt_file, 'r') as f:
            lines = f.readlines()
        
        new_lines = []
        for line in lines:
            parts = line.strip().split()
            if not parts:
                continue
            
            cls_id = int(parts[0])
            new_cls_id = get_new_index(cls_id)
            
            parts[0] = str(new_cls_id)
            new_lines.append(" ".join(parts) + "\n")
            
        with open(txt_file, 'w') as f:
            f.writelines(new_lines)
        changed_files += 1

    print(f"Berhasil meremap {changed_files} file label.")

    # Update data.yaml
    data['names'] = new_names
    data['nc'] = len(new_names)
    
    with open(yaml_path, 'w') as f:
        yaml.safe_dump(data, f, sort_keys=False)
        
    print("data.yaml berhasil diupdate!")

if __name__ == "__main__":
    import sys
    if len(sys.argv) > 1:
        dataset_dir = sys.argv[1]
    else:
        dataset_dir = os.path.join("datasets", "updated-dataset-balanced-1") # Ganti jika versinya beda
    remap_dataset(dataset_dir)
