
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/room_data_service.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color gold = Color(0xFFFFD45C);

  final TextEditingController roomNameController =
      TextEditingController();

  final ImagePicker _picker = ImagePicker();

  XFile? selectedImage;
  Uint8List? selectedImageBytes;

  String selectedCategory = 'আড্ডা';
  int selectedSeats = 12;
  bool isPrivate = false;
  bool creating = false;

  final List<String> categories = [
    'আড্ডা',
    'গানের আসর',
    'গেম',
    'বন্ধুত্ব',
    'অন্যান্য',
  ];

  @override
  void dispose() {
    roomNameController.dispose();
    super.dispose();
  }

  Future<void> _chooseImage(ImageSource source) async {
    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (image == null || !mounted) return;

      final bytes = await image.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception('ছবিটি পড়া যায়নি।');
      }

      setState(() {
        selectedImage = image;
        selectedImageBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ছবি নেওয়া যায়নি: $e')),
      );
    }
  }

  Future<void> _showImageOptions() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'রুমের ছবি নির্বাচন করুন',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: darkGreen,
                  ),
                ),
                const SizedBox(height: 15),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library,
                    color: mainGreen,
                  ),
                  title: const Text('গ্যালারি থেকে ছবি'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _chooseImage(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt,
                    color: mainGreen,
                  ),
                  title: const Text('ক্যামেরা দিয়ে ছবি তুলুন'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _chooseImage(ImageSource.camera);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> createRoom() async {
    if (creating) return;

    final roomName = roomNameController.text.trim();

    if (roomName.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('রুমের নাম কমপক্ষে ৩ অক্ষরের হতে হবে'),
        ),
      );
      return;
    }

    if (selectedImage == null || selectedImageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('প্রথমে রুমের একটি ছবি নির্বাচন করুন'),
        ),
      );
      return;
    }

    setState(() => creating = true);

    final roomID =
        'room_${DateTime.now().microsecondsSinceEpoch}';

    try {
      final service = RoomDataService.instance;

      final profile = await service.ensureProfile();

      await service.createLiveRoom(
        roomId: roomID,
        roomName: roomName,
        seatCount: selectedSeats,
        category: selectedCategory,
        isPrivate: isPrivate,
      );

      final imageUrl = await service.uploadRoomImage(
        roomId: roomID,
        image: selectedImage!,
      );

      if (!mounted) return;

      Navigator.pop(context, {
        'name': roomName,
        'roomID': roomID,
        'category': selectedCategory,
        'seats': selectedSeats,
        'isPrivate': isPrivate,
        'imageUrl': imageUrl,
        'host': profile['display_name'] ?? 'Fresh Live User',
        'isHost': true,
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => creating = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('রুম তৈরি হয়নি: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      appBar: AppBar(
        title: const Text('Create Room'),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: GestureDetector(
                onTap: creating ? null : _showImageOptions,
                child: Container(
                  width: 190,
                  height: 145,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: mainGreen,
                      width: 1.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: selectedImageBytes == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo,
                              size: 43,
                              color: mainGreen,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'রুমের ছবি দিন',
                              style: TextStyle(
                                color: darkGreen,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Gallery / Camera',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        )
                      : Image.memory(
                          selectedImageBytes!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          errorBuilder: (_, __, ___) {
                            return const Center(
                              child: Icon(
                                Icons.broken_image,
                                color: Colors.red,
                                size: 40,
                              ),
                            );
                          },
                        ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: TextButton.icon(
                onPressed: creating ? null : _showImageOptions,
                icon: const Icon(Icons.edit, color: mainGreen),
                label: const Text(
                  'ছবি নির্বাচন / পরিবর্তন করুন',
                  style: TextStyle(color: mainGreen),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Room Name',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: darkGreen,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: roomNameController,
              maxLength: 30,
              decoration: InputDecoration(
                hintText: 'Enter your room name',
                prefixIcon: const Icon(
                  Icons.edit,
                  color: mainGreen,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 15),
            const Text(
              'Room Category',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: darkGreen,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: selectedCategory,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                prefixIcon: const Icon(
                  Icons.category,
                  color: mainGreen,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: categories.map((category) {
                return DropdownMenuItem<String>(
                  value: category,
                  child: Text(category),
                );
              }).toList(),
              onChanged: creating
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => selectedCategory = value);
                      }
                    },
            ),
            const SizedBox(height: 24),
            const Text(
              'Number of Seats',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: darkGreen,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [12, 15, 30].map((seatCount) {
                final selected = selectedSeats == seatCount;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor:
                            selected ? mainGreen : Colors.white,
                        foregroundColor:
                            selected ? Colors.white : darkGreen,
                        side: BorderSide(
                          color: selected ? gold : mainGreen,
                          width: 1.5,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                      ),
                      onPressed: creating
                          ? null
                          : () {
                              setState(() {
                                selectedSeats = seatCount;
                              });
                            },
                      child: Text('$seatCount Seats'),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SwitchListTile(
                title: const Text(
                  'Private Room',
                  style: TextStyle(
                    color: darkGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text('Private room option'),
                secondary: const Icon(
                  Icons.lock,
                  color: mainGreen,
                ),
                value: isPrivate,
                activeColor: mainGreen,
                onChanged: creating
                    ? null
                    : (value) {
                        setState(() => isPrivate = value);
                      },
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: creating ? null : createRoom,
                icon: creating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add_circle),
                label: Text(
                  creating ? 'Creating...' : 'Create Room',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: mainGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
