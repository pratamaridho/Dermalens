import requests
import cv2
import numpy as np

URL = "http://localhost:8000/analyze"

def test_dummy_image(color=(255, 255, 255), name="bersih.jpg"):
    # Buat gambar kosong (bersih dari jerawat)
    img = np.full((640, 640, 3), color, dtype=np.uint8)
    cv2.imwrite(name, img)
    
    with open(name, "rb") as f:
        files = {"file": (name, f, "image/jpeg")}
        try:
            response = requests.post(URL, files=files)
            print(f"\n=== Hasil Tes Gambar: {name} ===")
            if response.status_code == 200:
                data = response.json()
                print(f"Total Lesi   : {data['total_lesions']}")
                print(f"GAGS Score   : {data['gags_score']} / 32")
                print(f"Kategori     : {data['gags_grade']}")
                print("Detail per Zona:")
                for z_name, z_data in data['zones'].items():
                    print(f" - {z_name.capitalize()}: {z_data['lesion_count']} lesi (Severity Max: {z_data['highest_severity']})")
            else:
                print(f"Error: {response.text}")
        except Exception as e:
            print(f"Gagal koneksi ke server: {e}")

if __name__ == "__main__":
    test_dummy_image(color=(255, 255, 255), name="bersih.jpg")
