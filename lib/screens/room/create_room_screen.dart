
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/zego_service.dart';
import '../../services/room_data_service.dart';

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

  bool _connecting = true;
  bool _roomConnected = false;
  bool _leaving = false;
  bool _loadingSeats = true;

  int? _mySeat;

  List<Map<String, dynamic>> _seatRows = [];
  Map<String, Map<String, dynamic>> _profiles = {};

  StreamSubscription<List<Map<String, dynamic>>>? _seatSubscription;

  String? _myUserID;
  String _myName = 'Fresh Live User';

  String get _roomID {
    final encoded = base64Url
        .encode(utf8.encode(widget.roomName))
        .replaceAll('=', '');

    return 'room_$encoded';
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _connectToRoom();
    });
  }

  Future<void> _connectToRoom() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;

      if (user == null) {
        throw Exception('প্রথমে Google দিয়ে লগইন করুন।');
      }

      _myUserID = user.id;

      final profile =
          await RoomDataService.instance.ensureProfile();

      _myName = (profile['display_name'] ?? 'Fresh Live User')
          .toString();

      await ZegoService.instance.joinRoom(
        roomID: _roomID,
        userID: user.id,
        userName: _myName,
      );

      await _loadSeats();

      _seatSubscription = RoomDataService.instance
          .watchRoomSeats(_roomID)
          .listen(
        (rows) {
          _updateSeatData(rows);
        },
        onError: (error) {
          debugPrint('Seat stream error: $error');
        },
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

  Future<void> _loadSeats() async {
    final rows = await RoomDataService.instance.getRoomSeats(_roomID);
    await _updateSeatData(rows);
  }

  Future<void> _updateSeatData(
    List<Map<String, dynamic>> rows,
  ) async {
    final userIds = rows
        .map((row) => row['user_id'])
        .where((id) => id != null)
        .map((id) => id.toString())
        .toSet()
        .toList();

    final profiles =
        await RoomDataService.instance.getProfiles(userIds);

    if (!mounted) return;

    setState(() {
      _seatRows = rows;
      _profiles = profiles;
      _loadingSeats = false;

      _mySeat = null;

      for (final row in rows) {
        if (row['user_id']?.toString() == _myUserID) {
          _mySeat = (row['seat_number'] as num).toInt() - 1;
          break;
        }
      }
    });
  }

  Map<String, dynamic>? _profileForSeat(int seatNumber) {
    for (final row in _seatRows) {
      final number = (row['seat_number'] as num).toInt();

      if (number == seatNumber + 1) {
        final userID = row['user_id']?.toString();

        if (userID == null) return null;

        return _profiles[userID];
      }
    }

    return null;
  }

  String? _userIdForSeat(int seatNumber) {
    for (final row in _seatRows) {
      final number = (row['seat_number'] as num).toInt();

      if (number == seatNumber + 1) {
        return row['user_id']?.toString();
      }
    }

    return null;
  }

  bool _isSeatOccupied(int seatNumber) {
    return _userIdForSeat(seatNumber) != null;
  }

  String _shortUserID(String userID) {
    return userID.replaceAll('-', '').toUpperCase().substring(0, 8);
  }

  Future<void> _toggleMicrophone(int index) async {
    if (_connecting || !_roomConnected || _leaving) {
      showMessage('রুমের সংযোগ প্রস্তুত হচ্ছে।');
      return;
    }

    final userID = _myUserID;

    if (userID == null) {
      showMessage('লগইন করা নেই।');
      return;
    }

    final occupiedBy = _userIdForSeat(index);

    if (occupiedBy != null && occupiedBy != userID) {
      showMessage('এই সিটটি অন্য ব্যবহারকারী নিয়েছেন।');
      return;
    }

    try {
      if (occupiedBy == userID) {
        if (ZegoService.instance.isPublishing) {
          await ZegoService.instance.stopTalking();

          if (!mounted) return;

          showMessage('মাইক্রোফোন বন্ধ হয়েছে।');
        } else {
          await _startMicrophone();
        }

        return;
      }

      await RoomDataService.instance.takeSeat(
        roomId: _roomID,
        seatNumber: index + 1,
      );

      if (!mounted) return;

      setState(() {
        _mySeat = index;
      });

      await _startMicrophone();
      await _loadSeats();
    } catch (e) {
      if (!mounted) return;
      showMessage('সিট নিতে সমস্যা হয়েছে: $e');
      await _loadSeats();
    }
  }

  Future<void> _startMicrophone() async {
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

    showMessage('আপনার মাইক্রোফোন চালু হয়েছে।');
  }

  Future<void> _toggleSound() async {
    if (!_roomConnected || _connecting) {
      showMessage('আগে রুমে সংযোগ করুন।');
      return;
    }

    if (_mySeat == null) {
      showMessage('আগে একটি খালি সিট নিন।');
      return;
    }

    await _toggleMicrophone(_mySeat!);
  }

  Future<void> _exitRoom() async {
    if (_leaving) return;

    setState(() {
      _leaving = true;
    });

    await _seatSubscription?.cancel();

    try {
      await ZegoService.instance.leaveRoom();
      await RoomDataService.instance.leaveSeat(_roomID);
    } catch (e) {
      debugPrint('Room leave error: $e');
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
    _seatSubscription?.cancel();
    unawaited(RoomDataService.instance.leaveSeat(_roomID));
    unawaited(ZegoService.instance.leaveRoom());
    super.dispose();
  }

  Widget _buildSeat(int index) {
    final userID = _userIdForSeat(index);
    final occupied = userID != null;
    final profile = _profileForSeat(index);

    final name = profile?['display_name']?.toString() ??
        (occupied ? 'Fresh Live User' : 'খালি সিট');

    final photo = profile?['photo_url']?.toString();
    final level = profile?['level'] ?? 1;

    final displayID = occupied
        ? _shortUserID(userID)
        : '';

    return ValueListenableBuilder<Set<String>>(
      valueListenable: ZegoService.instance.speakingUserIds,
      builder: (context, speakingUsers, child) {
        final isSpeaking =
            occupied && speakingUsers.contains(userID);

        return GestureDetector(
          onTap: () => _toggleMicrophone(index),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSpeaking
                      ? brightGreen.withOpacity(0.30)
                      : Colors.white24,
                  border: Border.all(
                    color: isSpeaking
                        ? brightGreen
                        : Colors.white38,
                    width: isSpeaking ? 3 : 1.5,
                  ),
                  boxShadow: isSpeaking
                      ? [
                          BoxShadow(
                            color: brightGreen.withOpacity(0.75),
                            blurRadius: 13,
                            spreadRadius: 2,
                          ),
                        ]
                      : [],
                ),
                child: ClipOval(
                  child: occupied && photo != null && photo.isNotEmpty
                      ? Image.network(
                          photo,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) {
                            return const Icon(
                              Icons.person,
                              color: Colors.white,
                              size: 27,
                            );
                          },
                        )
                      : Icon(
                          occupied
                              ? Icons.person
                              : Icons.event_seat_outlined,
                          color: occupied
                              ? Colors.white
                              : Colors.white70,
                          size: 25,
                        ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                occupied ? 'Lv.$level' : '${index + 1}',
                maxLines: 1,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                ),
              ),
              if (occupied)
                Text(
                  displayID,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 8,
                  ),
                )
              else
                const Text(
                  'Empty',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 8,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final int count = widget.seatCount.clamp(1, 30).toInt();
    final int rows = (count / 4).ceil();
    final double seatGridHeight =
        (rows * 83.0).clamp(83.0, 280.0).toDouble();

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
                  child: _loadingSeats
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: brightGreen,
                          ),
                        )
                      : GridView.builder(
                          padding: EdgeInsets.zero,
                          itemCount: count,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisExtent: 83,
                            crossAxisSpacing: 3,
                            mainAxisSpacing: 0,
                          ),
                          itemBuilder: (context, index) {
                            return _buildSeat(index);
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
