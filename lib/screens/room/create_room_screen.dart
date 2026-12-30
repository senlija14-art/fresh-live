import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/room_data_service.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  static const Color darkPurple = Color(0xFF24133D);
  static const Color mainPurple = Color(0xFF7B2CBF);
  static const Color accentPurple = Color(0xFFC77DFF);
  static const Color palePurple = Color(0xFFF4ECFA);

  final TextEditingController roomNameController =
      TextEditingController();

  final ImagePicker _picker = ImagePicker();

  XFile? selectedImage;
  Uint8List? selectedImageBytes;

  String savedImageUrl = '';
  Map<String, dynamic>? existingRoom;

  bool creating = false;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadExistingRoom();
  }

  @override
  void dispose() {
    roomNameController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingRoom() async {
    try {
      final service = RoomDataService.instance;

      await service.ensureProfile();

      final userId = service.currentUserId;
      if (userId == null) {
        throw Exception('প্রথমে লগইন করুন।');
      }

      final rooms = await service.getLiveRooms();

      for (final room in rooms) {
        if (room['owner_id']?.toString() == userId &&
            (room['room_id']?.toString().isNotEmpty ?? false)) {
          existingRoom = room;

          roomNameController.text =
              room['room_name']?.toString() ?? '';

          savedImageUrl =
              room['room_image_url']?.toString() ?? '';

          break;
        }
      }
    } catch (e) {
      debugPrint('Load saved room error: $e');
    }

    if (mounted) {
      setState(() => loading = false);
    }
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
          top: Radius.circular(22),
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
                    color: darkPurple,
                  ),
                ),
                const SizedBox(height: 15),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library,
                    color: mainPurple,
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
                    color: mainPurple,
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

  Widget _buildRoomPhoto() {
    if (selectedImageBytes != null) {
      return Image.memory(
        selectedImageBytes!,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
      );
    }

    if (savedImageUrl.isNotEmpty) {
      return Image.network(
        savedImageUrl,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return _emptyPhoto();
        },
      );
    }

    return _emptyPhoto();
  }

  Widget _emptyPhoto() {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_a_photo,
          size: 43,
          color: mainPurple,
        ),
        SizedBox(height: 8),
        Text(
          'রুমের ছবি দিন',
          style: TextStyle(
            color: darkPurple,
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
    );
  }

  Future<void> createRoom() async {
    if (creating) return;

    final roomName = roomNameController.text.trim();

    if (roomName.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'রুমের নাম কমপক্ষে ৩ অক্ষরের হতে হবে।',
          ),
        ),
      );
      return;
    }

    if (existingRoom == null &&
        (selectedImage == null || selectedImageBytes == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('রুম তৈরির আগে একটি ছবি নির্বাচন করুন।'),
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

      String roomID;
      String imageUrl;

      if (existingRoom != null) {
        // আগে তৈরি করা রুমই আবার খোলা হবে।
        roomID = existingRoom!['room_id'].toString();

        final oldName =
            existingRoom!['room_name']?.toString() ?? '';

        // মালিকের রুমের নাম পরিবর্তন হলে সংরক্ষণ।
        if (oldName != roomName) {
          await Supabase.instance.client
              .from('live_rooms')
              .update({'room_name': roomName})
              .eq('room_id', roomID)
              .eq('owner_id', userId);
        }

        imageUrl = savedImageUrl;

        // নতুন ছবি নির্বাচন করলে পুরোনো রুমের ছবিই পরিবর্তন হবে।
        if (selectedImage != null) {
          imageUrl = await service.uploadRoomImage(
            roomId: roomID,
            image: selectedImage!,
          );
        }
      } else {
        // প্রথমবার শুধু একটি রুম তৈরি হবে।
        roomID =
            'room_${DateTime.now().microsecondsSinceEpoch}';

        await service.createLiveRoom(
          roomId: roomID,
          roomName: roomName,
          seatCount: 20,
          category: 'আড্ডা',
          isPrivate: false,
        );

        imageUrl = await service.uploadRoomImage(
          roomId: roomID,
          image: selectedImage!,
        );
      }

      if (!mounted) return;

      Navigator.pop(context, {
        'name': roomName,
        'roomID': roomID,
        'category': 'আড্ডা',
        'seats': 20,
        'isPrivate': false,
        'imageUrl': imageUrl,
        'host': profile['display_name'] ?? 'Fresh Live User',
        'isHost': true,
        'existingRoom': existingRoom != null,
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
      backgroundColor: palePurple,
      appBar: AppBar(
        title: const Text('My Room'),
        backgroundColor: darkPurple,
        foregroundColor: Colors.white,
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(
                color: mainPurple,
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: GestureDetector(
                      onTap: creating ? null : _showImageOptions,
                      child: Container(
                        width: 210,
                        height: 155,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: accentPurple,
                            width: 2,
                          ),
                        ),
                        child: _buildRoomPhoto(),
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
                        color: mainPurple,
                      ),
                      label: const Text(
                        'ছবি নির্বাচন / পরিবর্তন করুন',
                        style: TextStyle(
                          color: mainPurple,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'Room Name',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: darkPurple,
                      fontSize: 15,
                    ),
                  ),

                  const SizedBox(height: 9),

                  TextField(
                    controller: roomNameController,
                    enabled: !creating,
                    maxLength: 30,
                    decoration: InputDecoration(
                      hintText: 'Enter your room name',
                      prefixIcon: const Icon(
                        Icons.edit,
                        color: mainPurple,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      counterStyle: const TextStyle(
                        color: mainPurple,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(
                          color: accentPurple,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(
                          color: mainPurple,
                          width: 2,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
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
                          : Icon(
                              existingRoom != null
                                  ? Icons.meeting_room
                                  : Icons.add_circle,
                            ),
                      label: Text(
                        creating
                            ? 'Please wait...'
                            : existingRoom != null
                                ? 'Open My Room'
                                : 'Create My Room',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: mainPurple,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            mainPurple.withOpacity(0.6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  if (existingRoom != null)
                    const Center(
                      child: Text(
                        'আপনার আগের রুমটি সংরক্ষিত আছে।',
                        style: TextStyle(
                          color: darkPurple,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
