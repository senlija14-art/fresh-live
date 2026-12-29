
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
  static const Color darkGreen = Color(0xFF005B66);
  static const Color mainGreen = Color(0xFF00AFC1);
  static const Color gold = Color(0xFF39D9E8);
  static const Color paleAqua = Color(0xFFE8FAFC);

  final TextEditingController roomNameController =
      TextEditingController();

  final ImagePicker _picker = ImagePicker();

  XFile? selectedImage;
  Uint8List? selectedImageBytes;

  String selectedCategory = 'আড্ডা';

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
    if (creating) return;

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
    if (creating) return;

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
          content: Text(
            'রুমের নাম কমপক্ষে ৩ অক্ষরের হতে হবে',
          ),
        ),
      );
      return;
    }

    setState(() => creating = true);

    try {
      final service = RoomDataService.instance;

      final profile = await service.ensureProfile();
      final userId = service.currentUserId;

      if (userId == null || userId.isEmpty) {
        throw Exception('ব্যবহারকারী লগইন করা নেই।');
      }

      // আগে নিজের রুম তৈরি থাকলে নতুন রুম তৈরি হবে না।
      final rooms = await service.getLiveRooms();

      Map<String, dynamic>? existingRoom;

      for (final room in rooms) {
        if (room['owner_id']?.toString() == userId &&
            (room['room_id']?.toString().isNotEmpty ?? false)) {
          existingRoom = room;
          break;
        }
      }

      // পুরোনো রুম পাওয়া গেলে সেটি খুলবে।
      if (existingRoom != null) {
        final existingId =
            existingRoom['room_id'].toString();

        final existingName =
            (existingRoom['room_name'] ?? roomName).toString();

        if (!mounted) return;

        Navigator.pop(context, {
          'name': existingName,
          'roomID': existingId,
          'category':
              existingRoom['category'] ?? selectedCategory,
          'seats': existingRoom['seat_count'] ?? 20,
          'isPrivate':
              existingRoom['is_private'] ?? false,
          'imageUrl':
              existingRoom['room_image_url'] ?? '',
          'host':
              profile['display_name'] ?? 'Fresh Live User',
          'isHost': true,
          'existingRoom': true,
        });

        return;
      }

      // নতুন রুমের জন্য ছবি প্রয়োজন।
      if (selectedImage == null ||
          selectedImageBytes == null) {
        throw Exception(
          'নতুন রুম তৈরির আগে রুমের ছবি নির্বাচন করুন।',
        );
      }

      final roomID =
          'room_${DateTime.now().microsecondsSinceEpoch}';

      // নতুন রুম তৈরি: নির্দিষ্ট ২০টি সিট।
      await service.createLiveRoom(
        roomId: roomID,
        roomName: roomName,
        seatCount: 20,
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
        'seats': 20,
        'isPrivate': isPrivate,
        'imageUrl': imageUrl,
        'host':
            profile['display_name'] ?? 'Fresh Live User',
        'isHost': true,
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => creating = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('রুম তৈরি/খোলা যায়নি: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: paleAqua,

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
                          mainAxisAlignment:
                              MainAxisAlignment.center,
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
                onPressed:
                    creating ? null : _showImageOptions,
                icon: const Icon(
                  Icons.edit,
                  color: mainGreen,
                ),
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
              enabled: !creating,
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
                        setState(() {
                          selectedCategory = value;
                        });
                      }
                    },
            ),

            const SizedBox(height: 20),

            // নির্দিষ্ট ২০টি সিট।
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),

              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: gold),
              ),

              child: const Row(
                children: [
                  Icon(
                    Icons.event_seat,
                    color: mainGreen,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Room Seats',
                      style: TextStyle(
                        color: darkGreen,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '20 Seats',
                    style: TextStyle(
                      color: mainGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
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

                subtitle: const Text(
                  'Private room option',
                ),

                secondary: const Icon(
                  Icons.lock,
                  color: mainGreen,
                ),

                value: isPrivate,
                activeColor: mainGreen,

                onChanged: creating
                    ? null
                    : (value) {
                        setState(() {
                          isPrivate = value;
                        });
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
                  creating
                      ? 'Please wait...'
                      : 'Create Room',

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
