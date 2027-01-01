
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/room_service.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  static const Color _background = Color(0xFF210039);
  static const Color _deepPurple = Color(0xFF310052);
  static const Color _gold = Color(0xFFFFD66B);
  static const String _bucket = 'room-images';
  static const List<int> _seatOptions = [10, 12, 15, 20, 30];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _picker = ImagePicker();

  Uint8List? _imageBytes;
  XFile? _selectedImage;

  int _selectedSeatCount = 12;
  bool _loading = true;
  bool _creating = false;

  Map<String, dynamic>? _existingRoom;

  @override
  void initState() {
    super.initState();
    _loadExistingRoom();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _message(String value) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        backgroundColor: _deepPurple,
      ),
    );
  }

  Future<void> _loadExistingRoom() async {
    try {
      final room = await RoomService.instance.getMyPermanentRoom();

      if (!mounted) return;

      setState(() {
        _existingRoom = room;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);
      _message('Could not check your existing room: $e');
    }
  }

  Future<void> _openExistingRoom() async {
    final room = _existingRoom;

    if (room == null || _creating) return;

    final roomId = room['room_id']?.toString() ?? '';

    if (roomId.isEmpty) {
      _message('Room ID is missing.');
      return;
    }

    setState(() => _creating = true);

    try {
      await RoomService.instance.joinRoom(roomId);

      if (!mounted) return;

      Navigator.pop<String>(context, roomId);
    } catch (e) {
      _message('Could not open room: $e');
    } finally {
      if (mounted) {
        setState(() => _creating = false);
      }
    }
  }

  Future<void> _pickImage() async {
    if (_creating) return;

    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();

      if (!mounted) return;

      setState(() {
        _selectedImage = image;
        _imageBytes = bytes;
      });
    } catch (e) {
      _message('Could not select image: $e');
    }
  }

  String _extension(String name) {
    final dot = name.lastIndexOf('.');

    if (dot < 0) return 'jpg';

    final ext = name.substring(dot + 1).toLowerCase();

    return ['jpg', 'jpeg', 'png', 'webp'].contains(ext)
        ? ext
        : 'jpg';
  }

  Future<void> _createRoom() async {
    if (_creating || !_formKey.currentState!.validate()) return;

    if (_imageBytes == null || _selectedImage == null) {
      _message('Please select a room photo.');
      return;
    }

    setState(() => _creating = true);

    final client = Supabase.instance.client;
    final user = client.auth.currentUser;

    if (user == null) {
      setState(() => _creating = false);
      _message('Please sign in first.');
      return;
    }

    try {
      final existing =
          await RoomService.instance.getMyPermanentRoom();

      if (existing != null) {
        final existingId =
            existing['room_id']?.toString() ?? '';

        if (existingId.isNotEmpty) {
          await RoomService.instance.joinRoom(existingId);

          if (mounted) {
            Navigator.pop<String>(context, existingId);
          }

          return;
        }
      }

      final roomId =
          'room_${user.id}_${DateTime.now().microsecondsSinceEpoch}';

      final ext = _extension(_selectedImage!.name);
      final imagePath = '${user.id}/$roomId.$ext';

      await client.storage.from(_bucket).uploadBinary(
        imagePath,
        _imageBytes!,
        fileOptions: FileOptions(
          contentType: ext == 'png'
              ? 'image/png'
              : ext == 'webp'
                  ? 'image/webp'
                  : 'image/jpeg',
          upsert: false,
        ),
      );

      final imageUrl =
          client.storage.from(_bucket).getPublicUrl(imagePath);

      final result = await client.rpc(
        'create_live_room',
        params: {
          'p_room_id': roomId,
          'p_room_name': _nameController.text.trim(),
          'p_seat_count': _selectedSeatCount,
          'p_category': 'Chat',
          'p_is_private': false,
        },
      );

      String savedId = roomId;

      if (result is String && result.isNotEmpty) {
        savedId = result;
      } else if (result is Map) {
        savedId =
            (result['room_id'] ?? result['id'] ?? roomId).toString();
      } else if (result is List &&
          result.isNotEmpty &&
          result.first is Map) {
        savedId =
            (result.first['room_id'] ?? roomId).toString();
      }

      await client
          .from('live_rooms')
          .update({
            'cover_image_url': imageUrl,
          })
          .eq('room_id', savedId);

      await RoomService.instance.joinRoom(savedId);

      if (!mounted) return;

      Navigator.pop<String>(context, savedId);
    } on PostgrestException catch (e) {
      _message('Room creation failed: ${e.message}');
    } on StorageException catch (e) {
      _message('Photo upload failed: ${e.message}');
    } catch (e) {
      _message('Unable to create room: $e');
    } finally {
      if (mounted) {
        setState(() => _creating = false);
      }
    }
  }

  Widget _button({
    required String text,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      height: 50,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF9200D8),
          foregroundColor: Colors.white,
          side: const BorderSide(color: _gold, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
    );
  }

  Widget _seatSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Voice Seats',
          style: TextStyle(
            color: _gold,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _seatOptions.map((count) {
            final selected = _selectedSeatCount == count;

            return ChoiceChip(
              label: Text('$count Seats'),
              selected: selected,
              selectedColor: const Color(0xFF9200D8),
              backgroundColor: _deepPurple,
              labelStyle: TextStyle(
                color: selected ? _gold : Colors.white,
                fontWeight: FontWeight.bold,
              ),
              side: BorderSide(
                color: selected ? _gold : Colors.white30,
              ),
              onSelected: _creating
                  ? null
                  : (_) {
                      setState(() {
                        _selectedSeatCount = count;
                      });
                    },
            );
          }).toList(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _deepPurple,
        foregroundColor: _gold,
        title: const Text(
          'CREATE ROOM',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: _gold),
            )
          : Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF19002D),
                    Color(0xFF4A087C),
                    Color(0xFF210039),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: SafeArea(
                child: _existingRoom != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.meeting_room_rounded,
                                color: _gold,
                                size: 64,
                              ),
                              const SizedBox(height: 15),
                              const Text(
                                'YOUR PERMANENT ROOM',
                                style: TextStyle(
                                  color: _gold,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _existingRoom!['room_name']
                                        ?.toString() ??
                                    'My Room',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 22),
                              _button(
                                text: _creating
                                    ? 'OPENING...'
                                    : 'OPEN MY ROOM',
                                icon: Icons.login_rounded,
                                onPressed: _creating
                                    ? null
                                    : _openExistingRoom,
                              ),
                            ],
                          ),
                        ),
                      )
                    : Form(
                        key: _formKey,
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            const Text(
                              'Create Your Live Room',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _gold,
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 20),
                            InkWell(
                              onTap: _pickImage,
                              child: Container(
                                height: 180,
                                decoration: BoxDecoration(
                                  color: _deepPurple,
                                  borderRadius:
                                      BorderRadius.circular(16),
                                  border: Border.all(color: _gold),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: _imageBytes == null
                                    ? const Center(
                                        child: Column(
                                          mainAxisSize:
                                              MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons
                                                  .add_photo_alternate,
                                              color: _gold,
                                              size: 42,
                                            ),
                                            SizedBox(height: 8),
                                            Text(
                                              'Select Room Photo',
                                              style: TextStyle(
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    : Image.memory(
                                        _imageBytes!,
                                        fit: BoxFit.cover,
                                      ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            TextFormField(
                              controller: _nameController,
                              maxLength: 40,
                              style: const TextStyle(
                                color: Colors.white,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Room Name',
                                labelStyle:
                                    const TextStyle(color: _gold),
                                filled: true,
                                fillColor: _deepPurple,
                                border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(13),
                                ),
                              ),
                              validator: (value) {
                                if (value == null ||
                                    value.trim().isEmpty) {
                                  return 'Enter room name.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 18),
                            _seatSelector(),
                            const SizedBox(height: 25),
                            _button(
                              text: _creating
                                  ? 'CREATING...'
                                  : 'CREATE ROOM',
                              icon: Icons.add_circle,
                              onPressed:
                                  _creating ? null : _createRoom,
                            ),
                          ],
                        ),
                      ),
              ),
            ),
    );
  }
}
