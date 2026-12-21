import cv2
import numpy as np
import os
import mediapipe as mp
from mediapipe.tasks import python
from mediapipe.tasks.python import vision
from ultralytics import YOLO

class AcnePipeline:
    def __init__(self, yolo_model_path="best_v11.pt", landmarker_path="face_landmarker.task"):
        self.yolo_model_path = yolo_model_path
        self.landmarker_path = landmarker_path
        
        # Inisialisasi YOLO
        print(f"[INFO] Memuat YOLOv8 dari: {yolo_model_path}")
        if os.path.exists(yolo_model_path):
            self.model = YOLO(yolo_model_path)
        else:
            print(f"[WARNING] Model {yolo_model_path} belum ada. Silakan jalankan training dulu.")
            self.model = None

        # Inisialisasi MediaPipe
        print(f"[INFO] Memuat MediaPipe Face Landmarker dari: {landmarker_path}")
        if os.path.exists(landmarker_path):
            base_options = python.BaseOptions(model_asset_path=landmarker_path)
            options = vision.FaceLandmarkerOptions(
                base_options=base_options,
                output_face_blendshapes=False,
                output_facial_transformation_matrixes=False,
                num_faces=1
            )
            self.landmarker = vision.FaceLandmarker.create_from_options(options)
        else:
            print(f"[WARNING] MediaPipe model {landmarker_path} belum ada.")
            self.landmarker = None

        # Definisi GAGS (Global Acne Grading System)
        self.ZONE_FACTORS = {
            "dahi": 2,
            "pipi_kanan": 2,
            "pipi_kiri": 2,
            "hidung": 1,
            "dagu": 1,
            "lainnya": 1
        }

        # Mengasumsikan nama kelas YOLO kamu adalah: komedo, papul, pustul, nodul
        self.SEVERITY_FACTORS = {
            "komedo": 1,
            "papul": 2,
            "pustul": 3,
            "nodul": 4
        }
    
    def get_face_landmarks(self, rgb_image):
        if not self.landmarker:
            return None
            
        mp_image = mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb_image)
        detection_result = self.landmarker.detect(mp_image)
        
        if not detection_result.face_landmarks:
            return None
            
        return detection_result.face_landmarks[0]

    def define_zones(self, landmarks_list, img_w, img_h):
        # Fallback values if no landmarks
        min_x, max_x = 0, img_w
        min_y, max_y = 0, img_h

        if landmarks_list:
            x_coords = [lm.x for lm in landmarks_list]
            y_coords = [lm.y for lm in landmarks_list]
            
            # Tambahkan margin kecil agar menutupi seluruh wajah hingga ke tepi
            margin_x = (max(x_coords) - min(x_coords)) * 0.1
            margin_y = (max(y_coords) - min(y_coords)) * 0.1
            
            min_x = max(0, int((min(x_coords) - margin_x) * img_w))
            max_x = min(img_w, int((max(x_coords) + margin_x) * img_w))
            min_y = max(0, int((min(y_coords) - margin_y) * img_h))
            max_y = min(img_h, int((max(y_coords) + margin_y) * img_h))
            
        face_w = max_x - min_x
        face_h = max_y - min_y
        
        # Grid proporsional relatif terhadap bounding box wajah
        dahi = np.array([
            [min_x, min_y], 
            [max_x, min_y], 
            [max_x, min_y + int(face_h*0.33)], 
            [min_x, min_y + int(face_h*0.33)]
        ], np.int32)
        
        pipi_kiri = np.array([
            [min_x, min_y + int(face_h*0.33)], 
            [min_x + int(face_w*0.35), min_y + int(face_h*0.33)], 
            [min_x + int(face_w*0.35), min_y + int(face_h*0.75)], 
            [min_x, min_y + int(face_h*0.75)]
        ], np.int32)
        
        pipi_kanan = np.array([
            [min_x + int(face_w*0.65), min_y + int(face_h*0.33)], 
            [max_x, min_y + int(face_h*0.33)], 
            [max_x, min_y + int(face_h*0.75)], 
            [min_x + int(face_w*0.65), min_y + int(face_h*0.75)]
        ], np.int32)
        
        hidung = np.array([
            [min_x + int(face_w*0.35), min_y + int(face_h*0.33)], 
            [min_x + int(face_w*0.65), min_y + int(face_h*0.33)], 
            [min_x + int(face_w*0.65), min_y + int(face_h*0.75)], 
            [min_x + int(face_w*0.35), min_y + int(face_h*0.75)]
        ], np.int32)
        
        dagu = np.array([
            [min_x, min_y + int(face_h*0.75)], 
            [max_x, min_y + int(face_h*0.75)], 
            [max_x, max_y], 
            [min_x, max_y]
        ], np.int32)
        
        return {
            "dahi": dahi,
            "pipi_kiri": pipi_kiri,
            "pipi_kanan": pipi_kanan,
            "hidung": hidung,
            "dagu": dagu
        }

    def analyze(self, image_bytes):
        np_arr = np.frombuffer(image_bytes, np.uint8)
        img = cv2.imdecode(np_arr, cv2.IMREAD_COLOR)
        
        if img is None:
            return {"error": "Invalid image"}
            
        img_h, img_w = img.shape[:2]
        rgb_img = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
        
        landmarks = self.get_face_landmarks(rgb_img)
        
        # Validasi: Tolak foto jika wajah tidak terdeteksi oleh MediaPipe
        if not landmarks:
            return {"error": "Wajah tidak terdeteksi. Pastikan wajah terlihat jelas dan tidak terpotong."}
            
        zones_polygons = self.define_zones(landmarks, img_w, img_h)

        # Inisialisasi struktur hasil
        results = {
            "total_lesions": 0,
            "gags_score": 0,
            "gags_grade": "Tidak Terdeteksi Jerawat",
            "zones": {z: {"lesion_count": 0, "highest_severity": 0, "lesions": []} for z in self.ZONE_FACTORS.keys()}
        }

        if self.model:
            yolo_results = self.model.predict(img, conf=0.15, verbose=False)
            boxes = yolo_results[0].boxes
            
            for box in boxes:
                x1, y1, x2, y2 = map(int, box.xyxy[0])
                cls_idx = int(box.cls[0])
                class_name = self.model.names[cls_idx].lower()
                conf = float(box.conf[0])
                
                cx, cy = (x1 + x2) // 2, (y1 + y2) // 2
                point = (cx, cy)
                
                # Assign ke zona
                assigned = False
                if zones_polygons:
                    for z_name, poly in zones_polygons.items():
                        if cv2.pointPolygonTest(poly, point, False) >= 0:
                            results["zones"][z_name]["lesion_count"] += 1
                            results["zones"][z_name]["lesions"].append(class_name)
                            
                            # Hitung max severity di zona ini
                            sev = self.SEVERITY_FACTORS.get(class_name, 0)
                            if sev > results["zones"][z_name]["highest_severity"]:
                                results["zones"][z_name]["highest_severity"] = sev
                                
                            assigned = True
                            break
                
                # Jika titik tidak masuk ke poligon wajah (berada di background), ABAIKAN!
                if not assigned:
                    continue
                            
                # gambar bounding box HANYA JIKA objek berada di wajah
                color = (0, 0, 255)
                cv2.rectangle(img, (x1, y1), (x2, y2), color, 2)
                cv2.putText(img, class_name, (x1, y1 - 5), cv2.FONT_HERSHEY_SIMPLEX, 0.5, color, 1)

                results["total_lesions"] += 1

        # Hitung GAGS Total
        total_gags_score = 0
        for z_name, z_data in results["zones"].items():
            factor = self.ZONE_FACTORS[z_name]
            sev = z_data["highest_severity"]
            local_score = factor * sev
            total_gags_score += local_score
            
            # Format value UI progress bar agar nilainya ada jika dibutuhkan
            z_data["percentage_covered"] = 0.0 # UI Flutter kita akan buang progress bar, tapi biarkan variabel ini agar tak error parsing
            
        results["gags_score"] = total_gags_score
        
        # Threshold GAGS (Max 32 for face-only)
        if total_gags_score == 0:
            results["gags_grade"] = "Tidak Terdeteksi Jerawat"
            results["recommendation"] = "Kondisi wajah baik. Pertahankan kebersihan wajah secara rutin dengan mencuci muka 2x sehari."
        elif total_gags_score <= 18:
            results["gags_grade"] = "Ringan"
            results["recommendation"] = "Gunakan pembersih wajah berbahan aktif ringan seperti Salicylic Acid (BHA) atau Benzoyl Peroxide. Jangan memencet jerawat."
        elif total_gags_score <= 30:
            results["gags_grade"] = "Sedang"
            results["recommendation"] = "Gunakan obat jerawat topikal secara teratur. Sangat disarankan untuk mulai berkonsultasi dengan dokter kulit (Sp.KK)."
        else:
            results["gags_grade"] = "Berat"
            results["recommendation"] = "Jerawat dalam kategori parah. Segera konsultasikan dengan dokter spesialis kulit (Sp.KK) untuk mendapatkan penanganan medis yang tepat."

        # Encode gambar dengan bounding box
        _, buffer = cv2.imencode('.jpg', img)
        import base64
        results["annotated_image_base64"] = base64.b64encode(buffer).decode('utf-8')

        return results
