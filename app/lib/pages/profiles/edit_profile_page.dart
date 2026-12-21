import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:mobileapp_skripsi/models/user.dart';
import 'package:provider/provider.dart';
import 'package:mobileapp_skripsi/providers/user_provider.dart';
import 'package:mobileapp_skripsi/core/theme.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _ageController = TextEditingController();
  String? _selectedGender;

  File? _selectedImage;
  bool _isUploadingPhoto = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final user = Provider.of<UserProvider>(context, listen: false).user;
    if (user != null) {
      _nameController.text = user.name;
      _phoneController.text = user.phoneNumber ?? '';
      _ageController.text = user.age?.toString() ?? '';
      _selectedGender = user.gender;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 8.h),
            Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              "Pilih Foto Profil",
              style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16.h),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: AppColors.primary),
              title: const Text("Pilih dari Galeri"),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: Icon(Icons.camera_alt_outlined, color: AppColors.primary),
              title: const Text("Ambil Foto"),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (picked != null) {
        setState(() => _selectedImage = File(picked.path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal memilih foto: $e")),
        );
      }
    }
  }

  // Simpan foto profil secara lokal di direktori dokumen aplikasi
  Future<String?> _savePhotoLocally(String userId) async {
    if (_selectedImage == null) return null;

    setState(() => _isUploadingPhoto = true);
    try {
      final fileExt = _selectedImage!.path.split('.').last;
      final appDir = await getApplicationDocumentsDirectory();
      final savedImage = await _selectedImage!.copy(
        '${appDir.path}/profile_$userId.$fileExt',
      );
      return savedImage.path;
    } catch (e) {
      debugPrint('❌ Gagal menyimpan foto: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Gagal menyimpan foto: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
      return null;
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          "Lengkapi Profil",
          style: AppTypography.heading2,
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(24.w),
        child: Column(
          children: [
            _buildPhotoProfile(userProvider),
            SizedBox(height: 32.h),

            _buildTextField(_nameController, "Nama Lengkap", Icons.person_outline),
            SizedBox(height: 16.h),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Email",
                    style: AppTypography.bodySmall.copyWith(fontWeight: FontWeight.w500),
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    children: [
                      Icon(Icons.email_outlined, size: 20.w,
                          color: AppColors.primary.withValues(alpha: 0.7)),
                      SizedBox(width: 12.w),
                      Text(
                        userProvider.user?.email ?? 'email@database.com',
                        style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  SizedBox(height: 4.h),
                ],
              ),
            ),

            SizedBox(height: 24.h),

            _buildTextField(_phoneController, "Nomor Telepon",
                Icons.phone_android_outlined,
                keyboardType: TextInputType.phone),
            SizedBox(height: 16.h),

            Row(
              children: [
                Expanded(
                  child: _buildTextField(_ageController, "Umur",
                      Icons.calendar_today_outlined,
                      keyboardType: TextInputType.number),
                ),
                SizedBox(width: 16.w),
                Expanded(child: _buildGenderDropdown()),
              ],
            ),

            SizedBox(height: 40.h),
            _buildSaveButton(userProvider),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoProfile(UserProvider userProvider) {
    final existingPhotoUrl = userProvider.user?.profilePicture;

    return Center(
      child: GestureDetector(
        onTap: _showImageSourceDialog,
        child: Stack(
          children: [
            CircleAvatar(
              radius: 50.r,
              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
              backgroundImage: _selectedImage != null
                  ? FileImage(_selectedImage!) as ImageProvider
                  : (existingPhotoUrl != null && existingPhotoUrl.isNotEmpty
                      ? FileImage(File(existingPhotoUrl)) as ImageProvider
                      : null),
              child: (_selectedImage == null &&
                      (existingPhotoUrl == null || existingPhotoUrl.isEmpty))
                  ? Icon(Icons.person, size: 50.w, color: AppColors.primary)
                  : null,
            ),

            if (_isUploadingPhoto)
              Positioned.fill(
                child: CircleAvatar(
                  radius: 50.r,
                  backgroundColor: Colors.black45,
                  child: const CircularProgressIndicator(color: Colors.white),
                ),
              ),

            Positioned(
              bottom: 0,
              right: 0,
              child: CircleAvatar(
                radius: 15.r,
                backgroundColor: AppColors.primary,
                child: Icon(Icons.camera_alt, size: 15.w, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    bool isReadOnly = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      readOnly: isReadOnly,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.primary),
        filled: isReadOnly,
        fillColor: isReadOnly ? Colors.grey.shade100 : Colors.transparent,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
      ),
    );
  }

  Widget _buildGenderDropdown() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedGender,
          hint: const Text("Gender"),
          isExpanded: true,
          items: ["Pria", "Wanita"].map((String value) {
            return DropdownMenuItem<String>(value: value, child: Text(value));
          }).toList(),
          onChanged: (val) => setState(() => _selectedGender = val),
        ),
      ),
    );
  }

  Widget _buildSaveButton(UserProvider provider) {
    final isLoading = provider.isLoading || _isUploadingPhoto;

    return SizedBox(
      width: double.infinity,
      height: 50.h,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.r)),
        ),
        onPressed: isLoading
            ? null
            : () async {
                if (_nameController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Nama tidak boleh kosong!")),
                  );
                  return;
                }

                final userId = provider.user?.id;

                // Simpan foto dulu kalau ada foto baru dipilih
                String? newPhotoUrl;
                if (_selectedImage != null && userId != null) {
                  newPhotoUrl = await _savePhotoLocally(userId);
                }

                if (!mounted) return;

                final updatedUser = UserModel(
                  id: userId,
                  name: _nameController.text.trim(),
                  email: provider.user?.email ?? '',
                  phoneNumber: _phoneController.text.trim(),
                  age: int.tryParse(_ageController.text),
                  gender: _selectedGender,
                  profilePicture: newPhotoUrl ?? provider.user?.profilePicture,
                  skinType: provider.user?.skinType,
                );

                final success = await provider.updateProfile(updatedUser);

                if (!mounted) return;

                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Profil Berhasil Diperbarui!"),
                      backgroundColor: Colors.green,
                    ),
                  );
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Gagal menyimpan profil, coba lagi."),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2),
              )
            : Text(
                "Simpan Perubahan",
                style: AppTypography.bodyLarge.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
              ),
      ),
    );
  }
}