from roboflow import Roboflow
import os

def download_acne_dataset():
    print("Memulai download dataset AcNowDataset Balanced dari Roboflow Universe...")
    rf = Roboflow(api_key="YOUR_ROBOFLOW_API_KEY_HERE")
    
    workspace_name = "acnowdataset-shwnp"
    project_name = "updated-dataset-balanced"
    
    try:
        project = rf.workspace(workspace_name).project(project_name)
        
        versions = project.versions()
        if not versions:
            print("Tidak ada versi yang tersedia.")
            return
            
        version = versions[-1]
        print(f"Menggunakan versi: {version.version}")
        
        # Download format YOLOv8 ke dalam folder datasets/acnow_dataset/
        dataset_path = os.path.join(os.getcwd(), "datasets", "acnow_dataset")
        
        print(f"Mendownload project {project_name} versi {version.version} ke {dataset_path}...")
        dataset = version.download(model_format="yolov8", location=dataset_path)
        
        print("\nDownload Selesai!")
        print(f"Dataset tersimpan di: {dataset.location}")
        
    except Exception as e:
        print(f"Terjadi kesalahan saat download: {e}")

if __name__ == "__main__":
    download_acne_dataset()
