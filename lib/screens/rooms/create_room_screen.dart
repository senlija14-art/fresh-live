
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final _formKey = GlobalKey<FormState>();
  final _roomNameController = TextEditingController();

  static const List<int> _seatOptions = [10, 12, 15, 20, 30];

  static const Map<String, String> _categories = {
    'আড্ডা': 'Chat',
    'গানের আসর': 'Music',
    'গেম': 'Games',
    'বন্ধুত্ব': 'Friendship',
    'অন্যান্য': 'Other',
  };

  int _seatCount = 12;
  String _category = 'আড্ডা';
  bool _isPrivate = false;
  bool _creating = false;

  @override
  void dispose() {
    _roomNameController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _createRoom() async {
    if (_creating || !_formKey.currentState!.validate()) return;

    final client = Supabase.instance.client;
    final user = client.auth.currentUser;

    if (user == null) {
      _showMessage('Please sign in first.');
      return;
    }

    setState(() => _creating = true);

    final generatedRoomId =
        'room_${user.id}_${DateTime.now().microsecondsSinceEpoch}';

    try {
      final result = await client.rpc(
        'create_live_room',
        params: {
          'p_room_id': generatedRoomId,
          'p_room_name': _roomNameController.text.trim(),
          'p_seat_count': _seatCount,
          'p_category': _category,
          'p_is_private': _isPrivate,
        },
      );

      String roomId = generatedRoomId;

      if (result is String && result.trim().isNotEmpty) {
        roomId = result.trim();
      } else if (result is Map) {
        final value = result['room_id'] ?? result['id'];
        if (value != null) roomId = value.toString();
      } else if (result is List && result.isNotEmpty) {
        final first = result.first;
        if (first is String) {
          roomId = first;
        } else if (first is Map) {
          final value = first['room_id'] ?? first['id'];
          if (value != null) roomId = value.toString();
        }
      }

      var savedRoom = await client
          .from('live_rooms')
          .select('room_id')
          .eq('room_id', roomId)
          .maybeSingle();

      if (savedRoom == null && roomId != generatedRoomId) {
        roomId = generatedRoomId;
        savedRoom = await client
            .from('live_rooms')
            .select('room_id')
            .eq('room_id', roomId)
            .maybeSingle();
      }

      if (savedRoom == null) {
        throw Exception(
          'Room creation could not be verified. Check the create_live_room function and database permissions.',
        );
      }

      if (!mounted) return;
      Navigator.pop<String>(context, roomId);
    } on PostgrestException catch (error) {
      _showMessage('Room creation failed: ${error.message}');
    } catch (error) {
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'CREATE ROOM',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppColors.deepPurple,
                      AppColors.purple,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.gold),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.mic_rounded,
                      color: AppColors.gold,
                      size: 45,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Create Your Live Room',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Create a room and talk with other users.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Room Name',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _roomNameController,
                maxLength: 40,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Enter room name',
                  prefixIcon: Icon(Icons.meeting_room_rounded),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a room name.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              const Text(
                'Room Category',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _category,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category_rounded),
                ),
                items: _categories.entries.map((entry) {
                  return DropdownMenuItem<String>(
                    value: entry.key,
                    child: Text(entry.value),
                  );
                }).toList(),
                onChanged: _creating
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _category = value);
                        }
                      },
              ),
              const SizedBox(height: 22),
              const Text(
                'Voice Seat Count',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: _seatOptions.map((count) {
                  return ChoiceChip(
                    label: Text('$count Seats'),
                    selected: _seatCount == count,
                    selectedColor: AppColors.gold,
                    onSelected: _creating
                        ? null
                        : (_) {
                            setState(() => _seatCount = count);
                          },
                  );
                }).toList(),
              ),
              const SizedBox(height: 22),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Private Room',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text(
                  'Only permitted users can enter this room.',
                ),
                value: _isPrivate,
                activeTrackColor: AppColors.purple,
                onChanged: _creating
                    ? null
                    : (value) {
                        setState(() => _isPrivate = value);
                      },
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _creating ? null : _createRoom,
                  icon: _creating
                      ? const SizedBox(
                          height: 19,
                          width: 19,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add_circle_outline_rounded),
                  label: Text(
                    _creating ? 'Creating Room...' : 'CREATE ROOM',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
