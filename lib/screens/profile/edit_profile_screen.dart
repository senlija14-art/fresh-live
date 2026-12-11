
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EditProfileScreen extends StatefulWidget {
  final String name;
  final String bio;
  final String country;
  final String gender;
  final String birthDate;
  final String photoUrl;

  const EditProfileScreen({
    super.key,
    required this.name,
    required this.bio,
    required this.country,
    required this.gender,
    required this.birthDate,
    this.photoUrl = '',
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);

  late final TextEditingController nameController;
  late final TextEditingController bioController;

  late String selectedCountry;
  late String selectedGender;
  late String selectedBirthDate;

  String photoUrl = '';
  Uint8List? selectedPhoto;
  String? selectedFileName;

  bool _saving = false;

  final ImagePicker _picker = ImagePicker();

  final List<String> countries = [
    'Bangladesh',
    'India',
    'Pakistan',
    'Philippines',
    'Others',
  ];

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(text: widget.name);
    bioController = TextEditingController(text: widget.bio);
    selectedCountry = widget.country;
    selectedGender = widget.gender;
    selectedBirthDate = widget.birthDate;
    photoUrl = widget.photoUrl;
  }

  @override
  void dispose() {
    nameController.dispose();
    bioController.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 900,
        maxHeight: 900,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();

      if (!mounted) return;

      setState(() {
        selectedPhoto = bytes;
        selectedFileName = image.name;
      });
    } catch (e) {
      _showMessage('ছবি নির্বাচন করা যায়নি: $e');
    }
  }

  // প্রতিবার নতুন আলাদা ফাইলের নামে ছবি আপলোড হবে।
  Future<String> _uploadPhoto() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    if (selectedPhoto == null) return photoUrl;

    final extension =
        (selectedFileName ?? 'jpg').split('.').last.toLowerCase();

    final safeExtension =
        ['jpg', 'jpeg', 'png', 'webp'].contains(extension)
            ? extension
            : 'jpg';

    final fileName =
        'avatar_${DateTime.now().microsecondsSinceEpoch}.$safeExtension';

    final filePath = '${user.id}/$fileName';

    final contentType = safeExtension == 'png'
        ? 'image/png'
        : safeExtension == 'webp'
            ? 'image/webp'
            : 'image/jpeg';

    await supabase.storage.from('avatars').uploadBinary(
      filePath,
      selectedPhoto!,
      fileOptions: FileOptions(
        contentType: contentType,
      ),
    );

    return supabase.storage
        .from('avatars')
        .getPublicUrl(filePath);
  }

  Future<void> _selectBirthDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000, 1, 1),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        selectedBirthDate =
            '${picked.day}/${picked.month}/${picked.year}';
      });
    }
  }

  Future<void> _saveProfile() async {
    final name = nameController.text.trim();

    if (name.length < 3) {
      _showMessage('কমপক্ষে ৩ অক্ষরের নাম দিন');
      return;
    }

    if (_saving) return;

    setState(() => _saving = true);

    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception('প্রথমে লগইন করুন।');
      }

      final uploadedPhoto = await _uploadPhoto();

      await supabase.from('profiles').upsert(
        {
          'user_id': user.id,
          'display_name': name,
          'photo_url':
              uploadedPhoto.isEmpty ? null : uploadedPhoto,
        },
        onConflict: 'user_id',
      );

      if (!mounted) return;

      Navigator.pop(context, {
        'name': name,
        'bio': bioController.text.trim(),
        'country': selectedCountry,
        'gender': selectedGender,
        'birthDate': selectedBirthDate,
        'photoUrl': uploadedPhoto,
      });
    } catch (e) {
      _showMessage('প্রোফাইল সেভ হয়নি: $e');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _profilePhoto() {
    ImageProvider? image;

    if (selectedPhoto != null) {
      image = MemoryImage(selectedPhoto!);
    } else if (photoUrl.isNotEmpty) {
      image = NetworkImage(photoUrl);
    }

    return GestureDetector(
      onTap: _choosePhoto,
      child: Column(
        children: [
          CircleAvatar(
            radius: 55,
            backgroundColor: mainGreen,
            backgroundImage: image,
            child: image == null
                ? const Icon(
                    Icons.person,
                    size: 65,
                    color: Colors.white,
                  )
                : null,
          ),
          const SizedBox(height: 10),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.camera_alt,
                color: mainGreen,
                size: 18,
              ),
              SizedBox(width: 6),
              Text(
                'Change Profile Photo',
                style: TextStyle(
                  color: mainGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _profilePhoto(),
            const SizedBox(height: 24),

            _field(
              label: 'Your Name',
              controller: nameController,
              icon: Icons.person,
            ),

            const SizedBox(height: 16),

            _field(
              label: 'About Me',
              controller: bioController,
              icon: Icons.info,
              maxLines: 3,
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: selectedCountry,
              decoration: const InputDecoration(
                labelText: 'Country',
                prefixIcon: Icon(Icons.flag),
                filled: true,
                fillColor: Colors.white,
              ),
              items: countries.map((country) {
                return DropdownMenuItem(
                  value: country,
                  child: Text(country),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => selectedCountry = value);
                }
              },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: selectedGender,
              decoration: const InputDecoration(
                labelText: 'Gender',
                prefixIcon: Icon(Icons.person_outline),
                filled: true,
                fillColor: Colors.white,
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Male',
                  child: Text('Male'),
                ),
                DropdownMenuItem(
                  value: 'Female',
                  child: Text('Female'),
                ),
                DropdownMenuItem(
                  value: 'Other',
                  child: Text('Other'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => selectedGender = value);
                }
              },
            ),

            const SizedBox(height: 16),

            InkWell(
              onTap: _selectBirthDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Date of Birth',
                  prefixIcon: Icon(Icons.calendar_month),
                  filled: true,
                  fillColor: Colors.white,
                ),
                child: Text(selectedBirthDate),
              ),
            ),

            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: mainGreen,
                  foregroundColor: Colors.white,
                ),
                onPressed: _saving ? null : _saveProfile,
                child: _saving
                    ? const CircularProgressIndicator(
                        color: Colors.white,
                      )
                    : const Text(
                        'Save Changes',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: mainGreen),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
