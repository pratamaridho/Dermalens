from ultralytics import YOLO
import os

def train():
    print("Memulai proses training YOLOv8 untuk GAGS Acne Detection (AcNowDataset)...")
    
    # Path ke file data.yaml dari dataset
    dataset_yaml = os.path.join(os.getcwd(), "datasets", "acnow_dataset", "data.yaml")
    
    if not os.path.exists(dataset_yaml):
        print(f"Error: File {dataset_yaml} tidak ditemukan!")
        print("Pastikan dataset sudah berhasil didownload dan berada di path yang benar.")
        return

    print("Inisialisasi model YOLOv8 Nano...")
    model = YOLO("yolov8n.pt") 

    print("Memulai proses training...")
    # Pengaturan untuk ekspor matrik evaluasi
    results = model.train(
        data=dataset_yaml,
        epochs=50,             # Bisa dinaikkan ke 100 jika komputer cukup kuat
        imgsz=640,             # Sesuai dengan resolusi dataset Roboflow
        batch=16,
        project="results",
        name="gags_yolov8n",
        device="cpu",          # Ganti ke "0" jika ada GPU
        save=True,             # Simpan weights
        save_period=10,        # Simpan checkpoint tiap 10 epoch
        val=True,              # Lakukan evaluasi validation
        plots=True             # Wajib True untuk men-generate Confusion Matrix dan mAP curves (BAB IV)
    )
    
    print("\nTraining selesai!")
    print("Kurva mAP, Precision-Recall, dan Confusion Matrix tersimpan di folder results/gags_yolov8n/")
    
    # Menyalin model terbaik ke folder backend
    best_model_path = os.path.join("results", "gags_yolov8n", "weights", "best.pt")
    backend_model_path = os.path.join("..", "backend", "best.pt")
    
    if os.path.exists(best_model_path):
        import shutil
        print(f"Menyalin {best_model_path} ke {backend_model_path}...")
        try:
            shutil.copy(best_model_path, backend_model_path)
            print("Berhasil! Sistem Backend kini sudah memakai model YOLOv8 terbaru yang terlatih.")
        except Exception as e:
            print(f"Gagal menyalin model: {e}")
    else:
        print("Warning: Model best.pt tidak ditemukan di direktori training.")

if __name__ == "__main__":
    train()
