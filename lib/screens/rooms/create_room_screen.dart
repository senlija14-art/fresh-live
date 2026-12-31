import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  static const Color _background = Color(0xFF210039);
  static const Color _deepPurple = Color(0xFF310052);
  static const Color _purple = Color(0xFF7900B8);
  static const Color _brightPurple = Color(0xFFB52CFF);
  static const Color _gold = Color(0xFFFFD66B);

  // Create this public bucket in Supabase Storage with upload permission.
  static const String _roomImageBucket = 'room-images';

  final _formKey = GlobalKey<FormState>();
  final _roomNameController = TextEditingController();
  final _imagePicker = ImagePicker();

  XFile? _selectedImage;
  Uint8List? _imageBytes;
  bool _creating = false;

  @override
  void dispose() {
    _roomNameController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _deepPurple,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pickRoomImage() async {
    if (_creating) return;

    try {
      final image = await _imagePicker.pickImage(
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
    } catch (error) {
      _showMessage('Could not select image: $error');
    }
  }

  String _fileExtension(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot < 0 || dot == fileName.length - 1) return 'jpg';

    final extension = fileName.substring(dot + 1).toLowerCase();
    const allowed = ['jpg', 'jpeg', 'png', 'webp'];
    return allowed.contains(extension) ? extension : 'jpg';
  }

  String _contentType(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }

  Future<void> _createRoom() async {
    if (_creating) return;
    if (!_formKey.currentState!.validate()) return;

    if (_selectedImage == null || _imageBytes == null) {
      _showMessage('Please select a room photo.');
      return;
    }

    final client = Supabase.instance.client;
    final user = client.auth.currentUser;

    if (user == null) {
      _showMessage('Please sign in first.');
      return;
    }

    setState(() => _creating = true);

    final roomId =
        'room_${user.id}_${DateTime.now().microsecondsSinceEpoch}';
    final extension = _fileExtension(_selectedImage!.name);
    final imagePath = '${user.id}/$roomId.$extension';

    var uploadedImage = false;

    try {
      await client.storage.from(_roomImageBucket).uploadBinary(
            imagePath,
            _imageBytes!,
            fileOptions: FileOptions(
              contentType: _contentType(extension),
              upsert: false,
            ),
          );
      uploadedImage = true;

      final imageUrl =
          client.storage.from(_roomImageBucket).getPublicUrl(imagePath);

      final result = await client.rpc(
        'create_live_room',
        params: {
          'p_room_id': roomId,
          'p_room_name': _roomNameController.text.trim(),
          'p_seat_count': 12,
          'p_category': 'Chat',
          'p_is_private': false,
        },
      );

      var savedRoomId = roomId;

      if (result is String && result.trim().isNotEmpty) {
        savedRoomId = result.trim();
      } else if (result is Map) {
        final value = result['room_id'] ?? result['id'];
        if (value != null) savedRoomId = value.toString();
      } else if (result is List && result.isNotEmpty) {
        final first = result.first;
        if (first is String && first.trim().isNotEmpty) {
          savedRoomId = first.trim();
        } else if (first is Map) {
          final value = first['room_id'] ?? first['id'];
          if (value != null) savedRoomId = value.toString();
        }
      }

      final savedRoom = await client
          .from('live_rooms')
          .select('room_id')
          .eq('room_id', savedRoomId)
          .maybeSingle();

      if (savedRoom == null) {
        throw Exception(
          'Room was not found after creation. Check the create_live_room RPC.',
        );
      }

      await client
          .from('live_rooms')
          .update({'cover_image_url': imageUrl})
          .eq('room_id', savedRoomId);

      if (!mounted) return;
      Navigator.pop<String>(context, savedRoomId);
    } on PostgrestException catch (error) {
      if (uploadedImage) {
        try {
          await client.storage.from(_roomImageBucket).remove([imagePath]);
        } catch (_) {}
      }
      _showMessage('Room creation failed: ${error.message}');
    } on StorageException catch (error) {
      _showMessage(
        'Room photo upload failed: ${error.message}. '
        'Check the "$_roomImageBucket" storage bucket and its upload policy.',
      );
    } catch (error) {
      if (uploadedImage) {
        try {
          await client.storage.from(_roomImageBucket).remove([imagePath]);
        } catch (_) {}
      }
      _showMessage('Unable to create room: $error');
    } finally {
      if (mounted) {
        setState(() => _creating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'CREATE ROOM',
          style: TextStyle(
            color: _gold,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF19002D),
              Color(0xFF4A087C),
              Color(0xFF7900A8),
              Color(0xFF210039),
            ],
          ),
        ),
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: _gold, width: 1.5),
                    gradient: const LinearGradient(
                      colors: [_deepPurple, _purple],
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x887F19D0),
                        blurRadius: 13,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.mic_rounded,
                        color: _gold,
                        size: 38,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Create Your Live Room',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Add a room photo and choose a name.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Room Photo',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: _pickRoomImage,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 172,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: _deepPurple.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _gold, width: 1.5),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _imageBytes == null
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_rounded,
                                color: _gold,
                                size: 42,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Tap to select room photo',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Choose an image from your gallery',
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          )
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.memory(
                                _imageBytes!,
                                fit: BoxFit.cover,
                              ),
                              Positioned(
                                right: 8,
                                bottom: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _deepPurple,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: _gold),
                                  ),
                                  child: const Text(
                                    'Change Photo',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Room Name',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _roomNameController,
                  enabled: !_creating,
                  maxLength: 40,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    counterStyle: const TextStyle(color: Colors.white60),
                    hintText: 'Enter room name',
                    hintStyle: const TextStyle(color: Colors.white54),
                    prefixIcon: const Icon(
                      Icons.meeting_room_rounded,
                      color: _gold,
                    ),
                    filled: true,
                    fillColor: _deepPurple.withValues(alpha: 0.8),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: BorderSide(
                        color: _gold.withValues(alpha: 0.8),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(
                        color: _gold,
                        width: 1.7,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: Colors.redAccent),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: Colors.redAccent),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a room name.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 49,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFFF4D67),
                          Color(0xFFD00036),
                          Color(0xFF85001F),
                        ],
                      ),
                      border: Border.all(color: _gold, width: 1.5),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x99FF1744),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _creating ? null : _createRoom,
                      icon: _creating
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.add_circle_outline_rounded,
                              color: Colors.white,
                            ),
                      label: Text(
                        _creating ? 'CREATING ROOM...' : 'CREATE ROOM',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
