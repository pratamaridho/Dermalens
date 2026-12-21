class UserModel {
  final String? id;
  final String name;
  final String email;
  final String? password;
  final String? phoneNumber;
  final int? age;
  final String? gender;
  final String? profilePicture;
  // --- TAMBAHKAN INI ---
  final String? skinType;

  UserModel({
    this.id,
    required this.name,
    required this.email,
    this.password,
    this.phoneNumber,
    this.age,
    this.gender,
    this.profilePicture,
    this.skinType, // Inisialisasi di constructor
  });

  // --- MENGUBAH JSON MENJADI OBJEK ---
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString(),
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phoneNumber: json['phone_number'],
      age: json['age'] is int ? json['age'] : int.tryParse(json['age']?.toString() ?? ''),
      gender: json['gender'],
      profilePicture: json['profile_picture'],
      // Ambil data skin_type dari database/API
      skinType: json['skin_type'],
    );
  }

  // --- MENGUBAH OBJEK MENJADI JSON ---
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'password': password,
      'phone_number': phoneNumber,
      'age': age,
      'gender': gender,
      'profile_picture': profilePicture,
      'skin_type': skinType, // Simpan ke database
    };
  }

  // --- FUNGSI COPYWITH (PENTING UNTUK UPDATE DATA DI PROVIDER) ---
  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phoneNumber,
    int? age,
    String? gender,
    String? skinType,
    String? profilePicture,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      password: password,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      profilePicture: profilePicture ?? this.profilePicture,
      skinType: skinType ?? this.skinType,
    );
  }
}
