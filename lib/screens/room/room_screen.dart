
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/zego_service.dart';

const Color darkGreen = Color(0xFF001B12);
const Color mainGreen = Color(0xFF063323);
const Color brightGreen = Color(0xFF20D99A);

class RoomScreen extends StatefulWidget {
  final String roomName;
  final int seatCount;

  const RoomScreen({
    super.key,
    this.roomName = 'Fresh Live',
    this.seatCount = 8,
  });

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  int selectedTab = 0;
  late List<bool> micSeats;

  bool _connecting = true;
  bool _roomConnected = false;
  bool _leaving = false;

  int? _mySeat;
  String _displayUserId = 'Loading...';
  String _displayUserName = 'Fresh Live User';
  int _displayLevel = 1;

  String get _roomID {
    final encoded = base64Url
        .encode(utf8.encode(widget.roomName))
        .replaceAll('=', '');

    return 'room_$encoded';
  }

  @override
  void initState() {
    super.initState();

    final int count = widget.seatCount.clamp(1, 30).toInt();
    micSeats = List<bool>.filled(count, false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCurrentProfile();
      _connectToRoom();
    });
  }

  String _makeDisplayId(String id) {
    final clean = id.replaceAll('-', '').toUpperCase();
    return clean.length >= 8 ? clean.substring(0, 8) : clean;
  }

  Future<void> _loadCurrentProfile() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      if (user == null) return;

      var profile = await supabase
          .from('profiles')
          .select('display_name, level')
          .eq('user_id', user.id)
          .maybeSingle();

      if (profile == null) {
        final metadata = user.userMetadata ?? {};
        final displayName = (metadata['full_name'] ??
                metadata['name'] ??
                user.email?.split('@').first ??
                'Fresh Live User')
            .toString();

        profile = await supabase
            .from('profiles')
            .upsert({
              'user_id': user.id,
              'display_name': displayName,
              'level': 1,
            }, onConflict: 'user_id')
            .select('display_name, level')
            .single();
      }

      if (!mounted) return;
      setState(() {
        _displayUserId = _makeDisplayId(user.id);
        _displayUserName =
            (profile?['display_name'] ?? 'Fresh Live User').toString();
        _displayLevel =
            int.tryParse((profile?['level'] ?? 1).toString()) ?? 1;
      });
    } catch (e) {
      debugPrint('Room profile loading error: $e');
    }
  }

  Future<void> _connectToRoom() async {
    try {
      final currentUser =
          Supabase.instance.client.auth.currentUser;

      final userID = currentUser?.id ??
          'guest_${DateTime.now().microsecondsSinceEpoch}';

      final userName = currentUser?.email
              ?.split('@')
              .first ??
          'FreshLiveUser';

      await ZegoService.instance.joinRoom(
        roomID: _roomID,
        userID: userID,
        userName: userName,
      );

      if (!mounted) return;

      setState(() {
        _connecting = false;
        _roomConnected = true;
      });

      showMessage('রুমে সংযোগ সফল হয়েছে।');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _connecting = false;
        _roomConnected = false;
      });

      showMessage('রুমে সংযোগ হয়নি: $e');
    }
  }

  Future<void> _toggleMicrophone(int index) async {
    if (_connecting || !_roomConnected || _leaving) {
      showMessage('রুমের সংযোগ প্রস্তুত হচ্ছে।');
      return;
    }

    try {
      if (ZegoService.instance.isPublishing) {
        await ZegoService.instance.stopTalking();

        if (!mounted) return;

        setState(() {
          micSeats = List<bool>.filled(micSeats.length, false);
          _mySeat = null;
        });

        showMessage('মাইক্রোফোন বন্ধ হয়েছে।');
        return;
      }

      final permission = await Permission.microphone.request();

      if (!permission.isGranted) {
        if (permission.isPermanentlyDenied) {
          showMessage(
            'মাইক্রোফোন চালু করতে ফোনের Settings থেকে অনুমতি দিন।',
          );
          await openAppSettings();
        } else {
          showMessage('মাইক্রোফোন ব্যবহারের অনুমতি দিন।');
        }
        return;
      }

      await ZegoService.instance.startTalking();

      if (!mounted) return;

      setState(() {
        micSeats = List<bool>.filled(micSeats.length, false);
        micSeats[index] = true;
        _mySeat = index;
      });

      showMessage('আপনার মাইক্রোফোন চালু হয়েছে।');
    } catch (e) {
      if (!mounted) return;
      showMessage('মাইক্রোফোন চালু হয়নি: $e');
    }
  }

  Future<void> _toggleSound() async {
    if (!_roomConnected || _connecting) {
      showMessage('আগে রুমে সংযোগ করুন।');
      return;
    }

    try {
      await _toggleMicrophone(_mySeat ?? 0);
    } catch (e) {
      showMessage('সমস্যা হয়েছে: $e');
    }
  }

  Future<void> _exitRoom() async {
    if (_leaving) return;

    setState(() {
      _leaving = true;
    });

    try {
      await ZegoService.instance.leaveRoom();
    } catch (e) {
      debugPrint('Zego leave error: $e');
    }

    if (!mounted) return;

    Navigator.pop(context);
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: mainGreen,
      ),
    );
  }

  @override
  void dispose() {
    unawaited(ZegoService.instance.leaveRoom());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int rows = (micSeats.length / 4).ceil();
    final double seatGridHeight =
        (rows * 72.0).clamp(72.0, 250.0).toDouble();

    return Scaffold(
      backgroundColor: darkGreen,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF071C13),
              Color(0xFF00150D),
              Color(0xFF002418),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(9, 7, 7, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 20,
                              backgroundColor: brightGreen,
                              child: Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.roomName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _connecting
                                        ? 'Connecting...'
                                        : _roomConnected
                                            ? 'Live Voice Room'
                                            : 'Connection failed',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              constraints: const BoxConstraints(
                                minWidth: 34,
                                minHeight: 34,
                              ),
                              padding: EdgeInsets.zero,
                              onPressed: () =>
                                  showMessage('Room Information'),
                              icon: const Icon(
                                Icons.card_giftcard_outlined,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 38,
                        minHeight: 38,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: _exitRoom,
                      icon: const Icon(
                        Icons.power_settings_new,
                        color: Colors.white,
                        size: 27,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                margin: const EdgeInsets.fromLTRB(14, 3, 14, 7),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: brightGreen.withOpacity(0.55)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.person, color: brightGreen, size: 19),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        '$_displayUserName  •  ID: $_displayUserId',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.shield, color: Colors.amber, size: 16),
                    const SizedBox(width: 3),
                    Text(
                      'Lv $_displayLevel',
                      style: const TextStyle(
                        color: Colors.amber,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 5,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.emoji_events,
                      color: Colors.amber,
                      size: 23,
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      '0',
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 18,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '0',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: SizedBox(
                  height: seatGridHeight,
                  child: GridView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: micSeats.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisExtent: 72,
                      crossAxisSpacing: 3,
                      mainAxisSpacing: 0,
                    ),
                    itemBuilder: (context, index) {
                      return GestureDetector(
                        onTap: () => _toggleMicrophone(index),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: micSeats[index]
                                    ? brightGreen.withOpacity(0.3)
                                    : Colors.white24,
                                border: Border.all(
                                  color: micSeats[index]
                                      ? brightGreen
                                      : Colors.white38,
                                  width: 1.5,
                                ),
                              ),
                              child: Icon(
                                micSeats[index]
                                    ? Icons.mic
                                    : Icons.mic_none,
                                color: micSeats[index]
                                    ? brightGreen
                                    : Colors.white70,
                                size: 25,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${index + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 3,
                ),
                child: Row(
                  children: [
                    tabButton('All', 0),
                    const SizedBox(width: 20),
                    tabButton('Message', 1),
                    const SizedBox(width: 20),
                    tabButton('Gift', 2),
                  ],
                ),
              ),

              Expanded(
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        14, 10, 65, 8,
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const CircleAvatar(
                                radius: 19,
                                backgroundColor: brightGreen,
                                child: Icon(
                                  Icons.volume_up,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(9),
                                  decoration: BoxDecoration(
                                    color: Colors.black26,
                                    borderRadius:
                                        BorderRadius.circular(9),
                                  ),
                                  child: const Text(
                                    'Welcome to Fresh Live! '
                                    'Please respect each other '
                                    'and chat kindly!',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Row(
                            children: [
                              CircleAvatar(
                                radius: 17,
                                backgroundColor: brightGreen,
                                child: Icon(
                                  Icons.person,
                                  color: Colors.white,
                                  size: 19,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Fresh Live Host',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 15),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.black26,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'A user joined the room',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Enjoy your time in Fresh Live!',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Positioned(
                      right: 3,
                      top: 75,
                      child: Column(
                        children: [
                          const Text(
                            '🎁',
                            style: TextStyle(fontSize: 34),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            '💎',
                            style: TextStyle(fontSize: 30),
                          ),
                          const SizedBox(height: 5),
                          ElevatedButton(
                            onPressed: () =>
                                showMessage('Treasure Chest'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepOrange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Open',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.25),
                  border: const Border(
                    top: BorderSide(color: Colors.white10),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    bottomButton(
                      Icons.sentiment_satisfied_alt,
                      'Hi',
                      () => showMessage('Hello!'),
                    ),
                    bottomButton(
                      Icons.chat,
                      '',
                      () => showMessage('Chat'),
                    ),
                    bottomButton(
                      Icons.sports_esports,
                      '',
                      () => showMessage('Games'),
                    ),
                    bottomButton(
                      Icons.card_giftcard,
                      '',
                      () => showMessage('Gifts'),
                      highlight: true,
                    ),
                    bottomButton(
                      ZegoService.instance.isPublishing
                          ? Icons.mic
                          : Icons.volume_up,
                      '',
                      _toggleSound,
                    ),
                    bottomButton(
                      Icons.apps,
                      '',
                      () => showMessage('More Options'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget tabButton(String title, int index) {
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedTab = index;
        });
      },
      child: Text(
        title,
        style: TextStyle(
          color: selectedTab == index
              ? Colors.white
              : Colors.white60,
          fontSize: 15,
          fontWeight: selectedTab == index
              ? FontWeight.bold
              : FontWeight.normal,
        ),
      ),
    );
  }

  Widget bottomButton(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool highlight = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: label == 'Hi' ? 62 : 39,
        height: 39,
        decoration: BoxDecoration(
          color: highlight
              ? brightGreen.withOpacity(0.25)
              : Colors.white12,
          shape: label == 'Hi'
              ? BoxShape.rectangle
              : BoxShape.circle,
          borderRadius: label == 'Hi'
              ? BorderRadius.circular(25)
              : null,
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 2),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
