
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/zego_service.dart';
import '../../services/room_data_service.dart';
import 'room_gift_dialog.dart';

const Color darkGreen = Color(0xFF001B12);
const Color mainGreen = Color(0xFF063323);
const Color brightGreen = Color(0xFF20D99A);

class RoomScreen extends StatefulWidget {
  final String roomName;
  final String roomID;
  final int seatCount;

  const RoomScreen({
    super.key,
    this.roomName = 'Fresh Live',
    this.roomID = '',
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
  int _displayCoins = 100000;

  StreamSubscription<List<Map<String, dynamic>>>? _seatSubscription;
  Map<int, Map<String, dynamic>> _seatProfiles = {};

  String get _roomID {
    if (widget.roomID.trim().isNotEmpty) {
      return widget.roomID.trim();
    }

    final encoded = base64Url
        .encode(utf8.encode(widget.roomName))
        .replaceAll('=', '');
    return 'room_$encoded';
  }

  @override
  void initState() {
    super.initState();

    final count = widget.seatCount.clamp(1, 30).toInt();
    micSeats = List<bool>.filled(count, false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCurrentProfile();
      _connectToRoom();
      _loadRoomSeats();
      _watchRoomSeats();
    });
  }

  String _makeDisplayId(String id) {
    final clean = id.replaceAll('-', '').toUpperCase();
    return clean.length >= 8 ? clean.substring(0, 8) : clean;
  }

  Future<void> _loadCurrentProfile() async {
    try {
      final profile = await RoomDataService.instance.ensureProfile();
      final user = Supabase.instance.client.auth.currentUser;

      if (user == null || !mounted) return;

      setState(() {
        _displayUserId = _makeDisplayId(user.id);
        _displayUserName =
            (profile['display_name'] ?? 'Fresh Live User').toString();
        _displayLevel =
            int.tryParse((profile['level'] ?? 1).toString()) ?? 1;
        _displayCoins =
            int.tryParse((profile['coin_balance'] ?? 100000).toString()) ??
                100000;
      });
    } catch (e) {
      debugPrint('Profile loading error: $e');
    }
  }

  Future<void> _connectToRoom() async {
    try {
      await _loadCurrentProfile();

      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser == null) {
        throw Exception('প্রথমে Google দিয়ে লগইন করুন।');
      }

      await ZegoService.instance.joinRoom(
        roomID: _roomID,
        userID: currentUser.id,
        userName: _displayUserName,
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

  Future<void> _loadRoomSeats() async {
    try {
      final rows = await RoomDataService.instance.getRoomSeats(_roomID);
      await _updateSeatProfiles(rows);
    } catch (e) {
      debugPrint('Room seats loading error: $e');
    }
  }

  void _watchRoomSeats() {
    _seatSubscription?.cancel();

    _seatSubscription = RoomDataService.instance
        .watchRoomSeats(_roomID)
        .listen(
      (rows) {
        unawaited(_updateSeatProfiles(rows));
      },
      onError: (error) {
        debugPrint('Seat realtime error: $error');
      },
    );
  }

  Future<void> _updateSeatProfiles(
    List<Map<String, dynamic>> rows,
  ) async {
    try {
      final userIds = rows
          .map((row) => row['user_id'].toString())
          .toSet()
          .toList();

      final profiles =
          await RoomDataService.instance.getProfiles(userIds);

      final updated = <int, Map<String, dynamic>>{};

      for (final row in rows) {
        final seatNumber =
            int.tryParse(row['seat_number'].toString());
        final userId = row['user_id'].toString();

        if (seatNumber == null) continue;

        final profile = profiles[userId] ?? {};
        updated[seatNumber] = {
          ...profile,
          'user_id': userId,
        };
      }

      if (!mounted) return;

      final myId = RoomDataService.instance.currentUserId;

      setState(() {
        _seatProfiles = updated;

        final myEntries = updated.entries.where(
          (entry) => entry.value['user_id'] == myId,
        );

        _mySeat = myEntries.isEmpty ? null : myEntries.first.key - 1;

        micSeats = List<bool>.generate(
          micSeats.length,
          (index) => updated[index + 1]?['user_id'] == myId,
        );
      });
    } catch (e) {
      debugPrint('Seat profile update error: $e');
    }
  }

  Future<void> _toggleMicrophone(int index) async {
    if (_connecting || !_roomConnected || _leaving) {
      showMessage('রুমের সংযোগ প্রস্তুত হচ্ছে।');
      return;
    }

    final userId = RoomDataService.instance.currentUserId;
    if (userId == null) {
      showMessage('প্রথমে Google দিয়ে লগইন করুন।');
      return;
    }

    final seatNumber = index + 1;
    final occupant = _seatProfiles[seatNumber];
    final occupantId = occupant?['user_id']?.toString();

    if (occupantId != null && occupantId != userId) {
      showMessage('এই সিটে অন্য একজন বসে আছেন।');
      return;
    }

    try {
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

      if (_mySeat == index &&
          ZegoService.instance.isPublishing) {
        await ZegoService.instance.stopTalking();
        await RoomDataService.instance.leaveSeat(_roomID);

        if (!mounted) return;

        setState(() {
          _mySeat = null;
          micSeats = List<bool>.filled(micSeats.length, false);
        });

        await _loadRoomSeats();
        showMessage('আপনি সিট ছেড়ে দিয়েছেন।');
        return;
      }

      if (_mySeat != null && _mySeat != index) {
        await ZegoService.instance.stopTalking();
        await RoomDataService.instance.leaveSeat(_roomID);
      }

      await RoomDataService.instance.takeSeat(
        roomId: _roomID,
        seatNumber: seatNumber,
      );

      try {
        await ZegoService.instance.startTalking();
      } catch (e) {
        await RoomDataService.instance.leaveSeat(_roomID);
        rethrow;
      }

      if (!mounted) return;

      setState(() {
        _mySeat = index;
        micSeats = List<bool>.filled(micSeats.length, false);
        micSeats[index] = true;
      });

      await _loadRoomSeats();
      showMessage('আপনি সিটে বসেছেন। মাইক্রোফোন চালু হয়েছে।');
    } catch (e) {
      if (!mounted) return;
      showMessage('সিট/মাইক্রোফোন চালু হয়নি: $e');
    }
  }

  Future<void> _openGiftDialog() async {
    final myId = RoomDataService.instance.currentUserId;

    if (myId == null) {
      showMessage('প্রথমে লগইন করুন।');
      return;
    }

    final recipients = _seatProfiles.entries
        .where((entry) => entry.value['user_id'] != myId)
        .toList();

    if (recipients.isEmpty) {
      showMessage('গিফট দেওয়ার জন্য রুমে অন্য ইউজার নেই।');
      return;
    }

    final selected =
        await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      backgroundColor: mainGreen,
      builder: (sheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'যাকে গিফট পাঠাবেন নির্বাচন করুন',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ...recipients.map((entry) {
                final profile = entry.value;
                final userId = profile['user_id'].toString();
                final name =
                    (profile['display_name'] ?? 'User').toString();
                final photo =
                    (profile['photo_url'] ?? '').toString();

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: brightGreen,
                    backgroundImage:
                        photo.isNotEmpty ? NetworkImage(photo) : null,
                    child: photo.isEmpty
                        ? const Icon(
                            Icons.person,
                            color: Colors.white,
                          )
                        : null,
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    'ID: ${_makeDisplayId(userId)}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  trailing: const Icon(
                    Icons.card_giftcard,
                    color: Colors.amber,
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext, profile);
                  },
                );
              }),
            ],
          ),
        );
      },
    );

    if (selected == null || !mounted) return;

    await showRoomGiftDialog(
      context: context,
      receiverId: selected['user_id'].toString(),
      receiverName:
          (selected['display_name'] ?? 'User').toString(),
      roomId: _roomID,
      onGiftSent: () async {
        await _loadCurrentProfile();
        await _loadRoomSeats();
      },
    );
  }

  Future<void> _toggleSound() async {
    if (!_roomConnected || _connecting) {
      showMessage('আগে রুমে সংযোগ করুন।');
      return;
    }

    if (_mySeat != null) {
      await _toggleMicrophone(_mySeat!);
    } else {
      showMessage('আগে একটি খালি সিটে বসুন।');
    }
  }

  Future<void> _exitRoom() async {
    if (_leaving) return;

    setState(() {
      _leaving = true;
    });

    try {
      await ZegoService.instance.stopTalking();
    } catch (_) {}

    try {
      await RoomDataService.instance.leaveSeat(_roomID);
    } catch (e) {
      debugPrint('Leave seat error: $e');
    }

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
    _seatSubscription?.cancel();
    unawaited(RoomDataService.instance.leaveSeat(_roomID));
    unawaited(ZegoService.instance.leaveRoom());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rows = (micSeats.length / 4).ceil();
    final seatGridHeight =
        (rows * 104.0).clamp(104.0, 360.0).toDouble();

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
                  border: Border.all(
                    color: brightGreen.withOpacity(0.55),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.person,
                      color: brightGreen,
                      size: 19,
                    ),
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
                    const Icon(
                      Icons.shield,
                      color: Colors.amber,
                      size: 16,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      'Lv $_displayLevel',
                      style: const TextStyle(
                        color: Colors.amber,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 9),
                    const Icon(
                      Icons.monetization_on,
                      color: Colors.amber,
                      size: 16,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      _displayCoins.toString(),
                      style: const TextStyle(
                        color: Colors.amber,
                        fontSize: 11,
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
                      mainAxisExtent: 104,
                      crossAxisSpacing: 3,
                      mainAxisSpacing: 0,
                    ),
                    itemBuilder: (context, index) {
                      final seatNumber = index + 1;
                      final profile = _seatProfiles[seatNumber];
                      final occupantId =
                          profile?['user_id']?.toString();

                      final isMine = occupantId != null &&
                          occupantId ==
                              RoomDataService.instance.currentUserId;

                      final name =
                          (profile?['display_name'] ?? '').toString();

                      final shortId = occupantId == null
                          ? ''
                          : _makeDisplayId(occupantId);

                      final photoUrl =
                          (profile?['photo_url'] ?? '').toString();

                      return GestureDetector(
                        onTap: () => _toggleMicrophone(index),
                        child: ValueListenableBuilder<Set<String>>(
                          valueListenable:
                              ZegoService.instance.speakingUserIds,
                          builder: (context, speakingIds, child) {
                            final isSpeaking = occupantId != null &&
                                speakingIds.contains(occupantId);

                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedContainer(
                                  duration:
                                      const Duration(milliseconds: 180),
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isSpeaking
                                        ? brightGreen.withOpacity(0.38)
                                        : profile != null
                                            ? Colors.white24
                                            : Colors.white10,
                                    border: Border.all(
                                      color: isSpeaking
                                          ? brightGreen
                                          : profile != null
                                              ? Colors.white70
                                              : Colors.white30,
                                      width: isSpeaking ? 3 : 1.5,
                                    ),
                                    boxShadow: isSpeaking
                                        ? [
                                            BoxShadow(
                                              color: brightGreen
                                                  .withOpacity(0.85),
                                              blurRadius: 16,
                                              spreadRadius: 3,
                                            ),
                                          ]
                                        : [],
                                  ),
                                  child: profile == null
                                      ? const Icon(
                                          Icons.add,
                                          color: Colors.white70,
                                          size: 25,
                                        )
                                      : (photoUrl.isNotEmpty
                                          ? ClipOval(
                                              child: Image.network(
                                                photoUrl,
                                                width: 52,
                                                height: 52,
                                                fit: BoxFit.cover,
                                                errorBuilder: (
                                                  context,
                                                  error,
                                                  stackTrace,
                                                ) {
                                                  return const Icon(
                                                    Icons.person,
                                                    color: Colors.white,
                                                    size: 25,
                                                  );
                                                },
                                              ),
                                            )
                                          : Icon(
                                              isSpeaking
                                                  ? Icons.mic
                                                  : Icons.person,
                                              color: isSpeaking
                                                  ? brightGreen
                                                  : Colors.white,
                                              size: 25,
                                            )),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  profile == null
                                      ? 'Seat $seatNumber'
                                      : (name.isEmpty ? 'User' : name),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isSpeaking
                                        ? brightGreen
                                        : Colors.white,
                                    fontSize: 9,
                                    fontWeight: isMine || isSpeaking
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                                if (profile != null) ...[
                                  Text(
                                    'ID: $shortId',
                                    maxLines: 1,
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 8,
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.monetization_on,
                                        color: Colors.amber,
                                        size: 10,
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        (profile['coin_balance'] ?? 100000)
                                            .toString(),
                                        maxLines: 1,
                                        style: const TextStyle(
                                          color: Colors.amber,
                                          fontSize: 8,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            );
                          },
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
                      padding: const EdgeInsets.fromLTRB(14, 10, 65, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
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
                                    borderRadius: BorderRadius.circular(9),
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
                      _openGiftDialog,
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
          color: selectedTab == index ? Colors.white : Colors.white60,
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
          shape: label == 'Hi' ? BoxShape.rectangle : BoxShape.circle,
          borderRadius:
              label == 'Hi' ? BorderRadius.circular(25) : null,
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 20,
            ),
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
