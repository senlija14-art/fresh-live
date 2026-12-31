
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

  final List<int> _seatOptions = [10, 12, 15, 20, 30];
  final List<String> _categories = [
    'আড্ডা',
    'গানের আসর',
    'গেম',
    'বন্ধুত্ব',
    'অন্যান্য',
  ];

  int _seatCount = 12;
  String _category = 'আড্ডা';
  bool _isPrivate = false;
  bool _creating = false;

  @override
  void dispose() {
    _roomNameController.dispose();
    super.dispose();
  }

  Future<void> _createRoom() async {
    if (!_formKey.currentState!.validate() || _creating) return;

    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      _showMessage('প্রথমে লগইন করো।');
      return;
    }

    setState(() => _creating = true);

    try {
      final result = await Supabase.instance.client.rpc(
        'create_live_room',
        params: {
          'p_room_id': 'room_${user.id}_${DateTime.now().microsecondsSinceEpoch}',
          'p_room_name': _roomNameController.text.trim(),
          'p_seat_count': _seatCount,
          'p_category': _category,
          'p_is_private': _isPrivate,
        },
      );

      if (!mounted) return;

      String? roomId;

      if (result is String && result.isNotEmpty) {
        roomId = result;
      } else if (result is Map) {
        roomId = (
          result['room_id'] ??
          result['id']
        )?.toString();
      } else if (result is List && result.isNotEmpty) {
        final first = result.first;
        if (first is Map) {
          roomId = (
            first['room_id'] ??
            first['id']
          )?.toString();
        } else if (first is String) {
          roomId = first;
        }
      }

      if (roomId != null && roomId.isNotEmpty) {
        Navigator.pop(context, roomId);
      } else {
        _showMessage(
          'রুম তৈরির অনুরোধ সফল হয়েছে। রুম ID ফেরত আসেনি; '
          'RPC return type যাচাই করতে হবে।',
        );
      }
    } on PostgrestException catch (error) {
      if (mounted) {
        _showMessage('রুম তৈরি হয়নি: ${error.message}');
      }
    } catch (error) {
      if (mounted) {
        _showMessage('সমস্যা হয়েছে: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _creating = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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
                padding: const EdgeInsets.all(20),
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
                      size: 42,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Create Your Live Room',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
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
                decoration: const InputDecoration(
                  hintText: 'রুমের নাম লিখো',
                  prefixIcon: Icon(Icons.meeting_room_rounded),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'রুমের নাম লিখতে হবে।';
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
                items: _categories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Text(category),
                  );
                }).toList(),
                onChanged: (value) {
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
                  final selected = _seatCount == count;

                  return ChoiceChip(
                    label: Text('$count Seats'),
                    selected: selected,
                    selectedColor: AppColors.gold,
                    onSelected: (_) {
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
                  'রুমটি ব্যক্তিগত রাখবে',
                ),
                value: _isPrivate,
                activeThumbColor: AppColors.purple,
                onChanged: (value) {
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
