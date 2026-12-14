
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/zego_service.dart';
import '../../services/room_data_service.dart';
import '../profile/item_bag_screen.dart';
import 'room_gift_dialog.dart';

const Color darkGreen = Color(0xFF001B12);
const Color mainGreen = Color(0xFF063323);
const Color brightGreen = Color(0xFF20D99A);
const Color receivingGreen = Color(0xFF008B45);

class RoomScreen extends StatefulWidget {
  final String roomName;
  final String roomID;
  final int seatCount;

  const RoomScreen({
    super.key,
    this.roomName = 'Fresh Live',
    this.roomID = '',
    this.seatCount = 12,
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
  String _displayCoverPhoto = '';
  String _displayPhotoUrl = '';
  String _displaySelectedFrame = '';

  int _displayCoins = 100000;
  int _displaySendingLevel = 0;
  int _displayReceivingLevel = 0;

  final TextEditingController _chatController =
      TextEditingController();

  final ScrollController _chatScrollController =
      ScrollController();

  final List<Map<String, String>> _messages = [];

  StreamSubscription<List<Map<String, dynamic>>>?
      _seatSubscription;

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

  Widget _withVipFrame({
    required String frameId,
    required double size,
    required Widget child,
  }) {
    if (frameId.trim().isEmpty) {
      return child;
    }

    return VipFrameAvatar(
      frameId: frameId,
      size: size,
      child: child,
    );
  }

  Widget _buildIdWithFrame(String publicId, String frameId) {
    final frame = frameInfo(frameId);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (frame != null) ...[
          Icon(
            frame.symbol,
            color: frame.colors.first,
            size: 15,
          ),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            'ID: $publicId',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _loadCurrentProfile() async {
    try {
      final profile =
          await RoomDataService.instance.ensureProfile();

      final user =
          Supabase.instance.client.auth.currentUser;

      if (user == null || !mounted) return;

      final publicIdRow = await Supabase.instance.client
          .from('user_public_ids')
          .select('public_id')
          .eq('user_id', user.id)
          .maybeSingle();

      if (!mounted) return;

      setState(() {
        _displayUserId = publicIdRow == null
            ? '—'
            : publicIdRow['public_id'].toString();

        _displayUserName =
            (profile['display_name'] ?? 'Fresh Live User')
                .toString();

        _displayCoverPhoto =
            (profile['cover_photo_url'] ?? '').toString();

        _displayPhotoUrl =
            (profile['photo_url'] ?? '').toString();

        _displaySelectedFrame =
            (profile['selected_frame'] ?? '').toString();

        _displayCoins =
            int.tryParse(
                  (profile['coin_balance'] ?? 100000).toString(),
                ) ??
                100000;

        _displaySendingLevel =
            int.tryParse(
                  (profile['sending_level'] ?? 0).toString(),
                ) ??
                0;

        _displayReceivingLevel =
            int.tryParse(
                  (profile['receiving_level'] ?? 0).toString(),
                ) ??
                0;
      });
    } catch (e) {
      debugPrint('Profile error: $e');
    }
  }

  Future<void> _connectToRoom() async {
    try {
      await _loadCurrentProfile();

      final user =
          Supabase.instance.client.auth.currentUser;

      if (user == null) {
        throw Exception('প্রথমে Google দিয়ে লগইন করুন।');
      }

      final blocked =
          await RoomDataService.instance.isBlockedFromRoom(_roomID);

      if (blocked) {
        throw Exception('আপনাকে এই রুমে ব্লক করা হয়েছে।');
      }

      await ZegoService.instance.joinRoom(
        roomID: _roomID,
        userID: user.id,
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
      final rows =
          await RoomDataService.instance.getRoomSeats(_roomID);

      await _updateSeatProfiles(rows);
    } catch (e) {
      debugPrint('Seat loading error: $e');
    }
  }

  void _watchRoomSeats() {
    _seatSubscription?.cancel();

    _seatSubscription =
        RoomDataService.instance.watchRoomSeats(_roomID).listen(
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

      final publicIdRows = userIds.isEmpty
          ? <Map<String, dynamic>>[]
          : await Supabase.instance.client
              .from('user_public_ids')
              .select('user_id, public_id')
              .inFilter('user_id', userIds);

      final publicIds = <String, String>{
        for (final item in publicIdRows)
          item['user_id'].toString(): item['public_id'].toString(),
      };

      final updated = <int, Map<String, dynamic>>{};

      for (final row in rows) {
        final number =
            int.tryParse(row['seat_number'].toString());

        final userId = row['user_id'].toString();

        if (number == null) continue;

        updated[number] = {
          ...(profiles[userId] ?? {}),
          'user_id': userId,
          'public_id': publicIds[userId] ?? '—',
          'selected_frame':
              profiles[userId]?['selected_frame'] ?? '',
        };
      }

      if (!mounted) return;

      final myId = RoomDataService.instance.currentUserId;

      setState(() {
        _seatProfiles = updated;

        final myEntries = updated.entries.where(
          (entry) => entry.value['user_id'] == myId,
        );

        _mySeat =
            myEntries.isEmpty ? null : myEntries.first.key - 1;

        micSeats = List<bool>.generate(
          micSeats.length,
          (index) =>
              updated[index + 1]?['user_id'] == myId,
        );
      });
    } catch (e) {
      debugPrint('Seat update error: $e');
    }
  }

  Future<void> _toggleMicrophone(int index) async {
    if (_connecting || !_roomConnected || _leaving) {
      showMessage('রুমের সংযোগ প্রস্তুত হচ্ছে।');
      return;
    }

    final userId = RoomDataService.instance.currentUserId;

    if (userId == null) {
      showMessage('প্রথমে লগইন করুন।');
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
      final permission =
          await Permission.microphone.request();

      if (!permission.isGranted) {
        if (permission.isPermanentlyDenied) {
          showMessage('Settings থেকে Microphone অনুমতি দিন।');
          await openAppSettings();
        } else {
          showMessage('মাইক্রোফোনের অনুমতি দিন।');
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
      showMessage('মাইক্রোফোন চালু হয়েছে।');
    } catch (e) {
      if (!mounted) return;
      showMessage('সিট/মাইক্রোফোন চালু হয়নি: $e');
    }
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

  void _openMyProfile() {
    final user =
        Supabase.instance.client.auth.currentUser;

    if (user == null) {
      showMessage('প্রথমে লগইন করুন।');
      return;
    }

    _showUserProfile({
      'user_id': user.id,
      'public_id': _displayUserId,
      'display_name': _displayUserName,
      'photo_url': _displayPhotoUrl,
      'cover_photo_url': _displayCoverPhoto,
      'selected_frame': _displaySelectedFrame,
      'coin_balance': _displayCoins,
      'sending_level': _displaySendingLevel,
      'receiving_level': _displayReceivingLevel,
    });
  }

  Widget _levelBadge({
    required IconData icon,
    required String title,
    required int level,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withOpacity(0.24),
              const Color(0xFF063323),
            ],
          ),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: color.withOpacity(0.55),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 5),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'LV $level',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLevelShowcase({
    required String photo,
    required String frameId,
    required String otherPhoto,
    required String otherFrameId,
    required int sendingLevel,
    required int receivingLevel,
  }) {
    Widget avatar(String image, String frame) {
      return _withVipFrame(
        frameId: frame,
        size: 76,
        child: Container(
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFB6FFE0),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: brightGreen.withOpacity(0.3),
                blurRadius: 12,
              ),
            ],
          ),
          child: CircleAvatar(
            radius: 32,
            backgroundColor: mainGreen,
            backgroundImage:
                image.isNotEmpty ? NetworkImage(image) : null,
            child: image.isEmpty
                ? const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 32,
                  )
                : null,
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 17,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF075B3B),
            Color(0xFF063323),
            Color(0xFF00452D),
          ],
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: brightGreen.withOpacity(0.75),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: brightGreen.withOpacity(0.20),
            blurRadius: 17,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                avatar(photo, frameId),
                const SizedBox(height: 7),
                const Text(
                  'SENDING',
                  style: TextStyle(
                    color: Color(0xFFB9FFE0),
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'LV $sendingLevel',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  brightGreen.withOpacity(0.25),
                  darkGreen.withOpacity(0.4),
                ],
              ),
              border: Border.all(
                color: brightGreen.withOpacity(0.65),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: brightGreen.withOpacity(0.2),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.favorite,
                  color: Color(0xFF8BFFC9),
                  size: 39,
                ),
                const SizedBox(height: 2),
                const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 17,
                ),
                const SizedBox(height: 3),
                Text(
                  'LV $sendingLevel / $receivingLevel',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              children: [
                avatar(otherPhoto, otherFrameId),
                const SizedBox(height: 7),
                const Text(
                  'RECEIVING',
                  style: TextStyle(
                    color: Color(0xFFB9FFE0),
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'LV $receivingLevel',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(
        icon,
        size: 17,
        color: brightGreen,
      ),
      label: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: brightGreen,
        side: BorderSide(
          color: brightGreen.withOpacity(0.55),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 9,
        ),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _profileBadge({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withOpacity(0.55),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileBottomIcon({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color color = brightGreen,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      color.withOpacity(0.38),
                      const Color(0xFF075B3B),
                    ],
                  ),
                  border: Border.all(
                    color: color.withOpacity(0.65),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.16),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showUserProfile(
    Map<String, dynamic> profile,
  ) async {
    final userId = (profile['user_id'] ?? '').toString();

    if (userId.isEmpty) return;

    var publicId = (profile['public_id'] ?? '').toString();

    if (publicId.isEmpty || publicId == '—') {
      try {
        final publicIdRow = await Supabase.instance.client
            .from('user_public_ids')
            .select('public_id')
            .eq('user_id', userId)
            .maybeSingle();

        publicId = publicIdRow == null
            ? '—'
            : publicIdRow['public_id'].toString();
      } catch (e) {
        debugPrint('Public ID loading error: $e');
        publicId = '—';
      }
    }

    final myId = RoomDataService.instance.currentUserId;
    final isSelf = myId == userId;

    var canManage = false;
    var isMuted = false;

    if (!isSelf && myId != null) {
      try {
        canManage =
            await RoomDataService.instance.canManageRoom(_roomID);

        if (canManage) {
          final mutedUsers =
              await RoomDataService.instance.getMutedUsers(_roomID);

          isMuted = mutedUsers.contains(userId);
        }
      } catch (e) {
        debugPrint('Room permission loading error: $e');
      }
    }

    if (!mounted) return;

    final name =
        (profile['display_name'] ?? 'Fresh Live User').toString();

    final photo =
        (profile['photo_url'] ?? '').toString();

    final selectedFrame =
        (profile['selected_frame'] ?? '').toString();

    final sendingLevel =
        int.tryParse((profile['sending_level'] ?? 0).toString()) ?? 0;

    final receivingLevel =
        int.tryParse((profile['receiving_level'] ?? 0).toString()) ?? 0;

    final otherPhoto = _displayPhotoUrl;
    final otherFrame = _displaySelectedFrame;

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.92,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0A5137),
                  Color(0xFF063323),
                  Color(0xFF001B12),
                ],
              ),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white38,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // বড় প্রোফাইল ছবি ও VIP ফ্রেম
                  Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: brightGreen.withOpacity(0.12),
                      border: Border.all(
                        color: brightGreen.withOpacity(0.8),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: brightGreen.withOpacity(0.25),
                          blurRadius: 22,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Center(
                      child: _withVipFrame(
                        frameId: selectedFrame,
                        size: 120,
                        child: CircleAvatar(
                          radius: 52,
                          backgroundColor: mainGreen,
                          backgroundImage:
                              photo.isNotEmpty ? NetworkImage(photo) : null,
                          child: photo.isEmpty
                              ? const Icon(
                                  Icons.person,
                                  color: Colors.white,
                                  size: 50,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 13),

                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF0A6846),
                          Color(0xFF063323),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: brightGreen.withOpacity(0.65),
                      ),
                    ),
                    child: _buildIdWithFrame(
                      publicId,
                      selectedFrame,
                    ),
                  ),

                  const SizedBox(height: 15),

                  // লেভেল ব্যাজ
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _profileBadge(
                        icon: Icons.card_giftcard,
                        text: 'SENDER LV $sendingLevel',
                        color: brightGreen,
                      ),
                      _profileBadge(
                        icon: Icons.workspace_premium,
                        text: 'RECEIVER LV $receivingLevel',
                        color: const Color(0xFF8BFFC9),
                      ),
                    ],
                  ),

                  const SizedBox(height: 17),

                  // দুই পাশের ছবি ও মাঝখানে হার্ট
                  _buildLevelShowcase(
                    photo: photo,
                    frameId: selectedFrame,
                    otherPhoto: otherPhoto,
                    otherFrameId: otherFrame,
                    sendingLevel: sendingLevel,
                    receivingLevel: receivingLevel,
                  ),

                  const SizedBox(height: 18),

                  // Follow, Hi, Mention, Gift
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.045),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: brightGreen.withOpacity(0.22),
                      ),
                    ),
                    child: Row(
                      children: [
                        _profileBottomIcon(
                          icon: Icons.person_add_alt_1,
                          label: 'Follow',
                          color: brightGreen,
                          onTap: () {
                            Navigator.pop(sheetContext);
                            showMessage(
                              'Follow সিস্টেম পরবর্তী ধাপে যুক্ত করা হবে।',
                            );
                          },
                        ),
                        _profileBottomIcon(
                          icon: Icons.waving_hand,
                          label: 'Hi',
                          color: const Color(0xFFFFD166),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _addLocalMessage(
                              '👋 Hi!',
                              _displayUserName,
                            );
                            showMessage('Hi পাঠানো হয়েছে!');
                          },
                        ),
                        _profileBottomIcon(
                          icon: Icons.alternate_email,
                          label: 'Mention',
                          color: const Color(0xFF75C8FF),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _openChat(
                              initialText: '@$name ',
                            );
                          },
                        ),
                        _profileBottomIcon(
                          icon: Icons.card_giftcard,
                          label: 'Gift',
                          color: const Color(0xFFFF9E80),
                          onTap: () {
                            Navigator.pop(sheetContext);

                            showRoomGiftDialog(
                              context: context,
                              receiverId: userId,
                              receiverName: name,
                              roomId: _roomID,
                              onGiftSent: () async {
                                await _loadCurrentProfile();
                                await _loadRoomSeats();
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  if (!isSelf) ...[
                    const SizedBox(height: 17),

                    if (canManage) ...[
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _profileActionButton(
                            icon: isMuted
                                ? Icons.volume_up
                                : Icons.volume_off,
                            label: isMuted
                                ? 'Unmute User'
                                : 'Mute User',
                            onTap: () {
                              Navigator.pop(sheetContext);
                              _changeRoomMute(userId, !isMuted);
                            },
                          ),
                          _profileActionButton(
                            icon: Icons.block,
                            label: 'Block in Room',
                            onTap: () {
                              Navigator.pop(sheetContext);
                              _blockRoomUser(userId, name);
                            },
                          ),
                          _profileActionButton(
                            icon: Icons.admin_panel_settings,
                            label: 'Make Admin',
                            onTap: () {
                              Navigator.pop(sheetContext);
                              _makeRoomAdmin(userId, name);
                            },
                          ),
                          _profileActionButton(
                            icon: Icons.workspace_premium,
                            label: 'Add to VIP',
                            onTap: () {
                              Navigator.pop(sheetContext);
                              _addRoomVip(userId, name);
                            },
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 9),

                    _profileActionButton(
                      icon: Icons.flag_outlined,
                      label: 'Report User',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _reportRoomUser(userId, name);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _changeRoomMute(
    String userId,
    bool muted,
  ) async {
    try {
      await RoomDataService.instance.setRoomMute(
        roomId: _roomID,
        userId: userId,
        muted: muted,
      );

      if (mounted) {
        showMessage(
          muted
              ? 'এই রুমে সদস্যকে Mute করা হয়েছে।'
              : 'এই রুমে সদস্যকে Unmute করা হয়েছে।',
        );
      }
    } catch (e) {
      if (mounted) {
        showMessage('Mute পরিবর্তন হয়নি: $e');
      }
    }
  }

  Future<void> _blockRoomUser(
    String userId,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: mainGreen,
          title: const Text(
            'রুম থেকে Block করবেন?',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            '$name-কে শুধু এই রুমে ব্লক করা হবে। অন্য রুমে তার অ্যাকাউন্ট ব্লক হবে না।',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Block'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await RoomDataService.instance.blockRoomMember(
        roomId: _roomID,
        userId: userId,
      );

      await _loadRoomSeats();

      if (mounted) {
        showMessage('$name-কে এই রুমে Block করা হয়েছে।');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Block করা যায়নি: $e');
      }
    }
  }

  Future<void> _makeRoomAdmin(
    String userId,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: mainGreen,
          title: const Text(
            'Make Admin',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            '$name-কে এই রুমের Admin করবেন?',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await RoomDataService.instance.setRoomAdmin(
        roomId: _roomID,
        userId: userId,
        makeAdmin: true,
      );

      if (mounted) {
        showMessage('$name এখন এই রুমের Admin।');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Admin করা যায়নি: $e');
      }
    }
  }

  Future<void> _addRoomVip(
    String userId,
    String name,
  ) async {
    try {
      await RoomDataService.instance.addRoomVip(
        roomId: _roomID,
        userId: userId,
      );

      if (mounted) {
        showMessage('$name-কে এই রুমের VIP করা হয়েছে।');
      }
    } catch (e) {
      if (mounted) {
        showMessage('VIP করা যায়নি: $e');
      }
    }
  }

  Future<void> _reportRoomUser(
    String userId,
    String name,
  ) async {
    final controller = TextEditingController();

    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: mainGreen,
          title: const Text(
            'Report User',
            style: TextStyle(color: Colors.white),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 3,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'রিপোর্টের কারণ লিখুন',
              hintStyle: TextStyle(color: Colors.white54),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: brightGreen),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: brightGreen),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = controller.text.trim();

                if (value.isNotEmpty) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (reason == null || reason.trim().isEmpty) return;

    try {
      await RoomDataService.instance.reportRoomMember(
        roomId: _roomID,
        userId: userId,
        reason: reason.trim(),
      );

      if (mounted) {
        showMessage('$name-এর বিরুদ্ধে রিপোর্ট পাঠানো হয়েছে।');
      }
    } catch (e) {
      if (mounted) {
        showMessage('রিপোর্ট পাঠানো যায়নি: $e');
      }
    }
  }

  void _sendHi() {
    _addLocalMessage('👋 Hi!', _displayUserName);
    showMessage('Hi পাঠানো হয়েছে!');
  }

  Future<void> _openChat({String initialText = ''}) async {
    _chatController.text = initialText;
    _chatController.selection = TextSelection.collapsed(
      offset: _chatController.text.length,
    );

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: mainGreen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 18,
              bottom:
                  MediaQuery.of(sheetContext).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Room Chat',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: _chatController,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'আপনার মেসেজ লিখুন...',
                    hintStyle:
                        const TextStyle(color: Colors.white54),
                    filled: true,
                    fillColor: darkGreen,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: IconButton(
                      onPressed: () {
                        _sendChatMessage();
                        Navigator.pop(sheetContext);
                      },
                      icon: const Icon(
                        Icons.send,
                        color: brightGreen,
                      ),
                    ),
                  ),
                  onSubmitted: (_) {
                    _sendChatMessage();
                    Navigator.pop(sheetContext);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _sendChatMessage() {
    final message = _chatController.text.trim();

    if (message.isEmpty) return;

    _addLocalMessage(message, _displayUserName);
    showMessage('মেসেজ যোগ করা হয়েছে।');
  }

  void _addLocalMessage(String message, String sender) {
    if (!mounted) return;

    setState(() {
      _messages.add({
        'name': sender,
        'message': message,
      });
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _openGames() {
    showModalBottomSheet(
      context: context,
      backgroundColor: mainGreen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (sheetContext) {
        final games = [
          {'name': 'Ludo', 'icon': Icons.casino},
          {'name': 'Quiz', 'icon': Icons.quiz},
          {'name': 'Lucky Wheel', 'icon': Icons.cyclone},
          {'name': 'Guess Number', 'icon': Icons.numbers},
        ];

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Room Games',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 18),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: games.length,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 2.2,
                  ),
                  itemBuilder: (context, index) {
                    final game = games[index];

                    return InkWell(
                      onTap: () {
                        Navigator.pop(sheetContext);

                        showMessage(
                          '${game['name']} গেমটি এখনো যুক্ত করা হয়নি।',
                        );
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: darkGreen,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: brightGreen),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              game['icon'] as IconData,
                              color: brightGreen,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              game['name'] as String,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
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
      showMessage('গিফট দেওয়ার জন্য অন্য ইউজার নেই।');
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

                final name =
                    (profile['display_name'] ?? 'User').toString();

                final photo =
                    (profile['photo_url'] ?? '').toString();

                final frameId =
                    (profile['selected_frame'] ?? '').toString();

                return ListTile(
                  leading: _withVipFrame(
                    frameId: frameId,
                    size: 42,
                    child: CircleAvatar(
                      radius: 21,
                      backgroundColor: brightGreen,
                      backgroundImage: photo.isNotEmpty
                          ? NetworkImage(photo)
                          : null,
                      child: photo.isEmpty
                          ? const Icon(
                              Icons.person,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: _buildIdWithFrame(
                    (profile['public_id'] ?? '—').toString(),
                    frameId,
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

  void _openMoreOptions() {
    final tools = <Map<String, dynamic>>[
      {'name': 'Room Mode', 'icon': Icons.home_work_outlined},
      {'name': 'Red Pack', 'icon': Icons.card_giftcard},
      {'name': 'PK', 'icon': Icons.sports_mma},
      {'name': 'Clear Chat', 'icon': Icons.cleaning_services},
      {'name': 'Seat Income', 'icon': Icons.savings_outlined},
      {'name': 'Music', 'icon': Icons.music_note},
      {'name': 'Room Theme', 'icon': Icons.style},
      {'name': 'Sound Effects', 'icon': Icons.graphic_eq},
      {'name': 'Effects', 'icon': Icons.auto_awesome},
      {'name': 'Share', 'icon': Icons.share},
      {'name': 'Unlock', 'icon': Icons.lock_open},
      {'name': 'Videos', 'icon': Icons.ondemand_video},
      {'name': 'Apply', 'icon': Icons.pan_tool_alt},
      {'name': 'Voice Quality', 'icon': Icons.tune},
      {'name': 'Photo', 'icon': Icons.photo},
      {'name': 'Room Members', 'icon': Icons.people},
      {'name': 'Refresh Seats', 'icon': Icons.refresh},
      {'name': 'Room Info', 'icon': Icons.info_outline},
      {'name': 'Leave Room', 'icon': Icons.exit_to_app},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF071B15),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.72,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white38,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 18, 18, 14),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Tools',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
                    itemCount: tools.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 6,
                      childAspectRatio: 0.78,
                    ),
                    itemBuilder: (context, index) {
                      final item = tools[index];

                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          Navigator.pop(sheetContext);

                          final name = item['name'] as String;

                          switch (name) {
                            case 'Room Members':
                              _showMembers();
                              break;
                            case 'Refresh Seats':
                              _loadRoomSeats();
                              showMessage('সিট আপডেট করা হচ্ছে।');
                              break;
                            case 'Room Info':
                              _showRoomInformation();
                              break;
                            case 'Leave Room':
                              _exitRoom();
                              break;
                            case 'Clear Chat':
                              setState(() => _messages.clear());
                              showMessage('চ্যাট পরিষ্কার হয়েছে।');
                              break;
                            default:
                              showMessage(
                                '$name অপশনটি পরবর্তী ধাপে চালু করা হবে।',
                              );
                          }
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.07),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: brightGreen.withOpacity(0.45),
                                ),
                              ),
                              child: Icon(
                                item['icon'] as IconData,
                                color: Colors.white,
                                size: 29,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              item['name'] as String,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                height: 1.15,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showMembers() {
    showModalBottomSheet(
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
                  'Room Members',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ..._seatProfiles.entries.map((entry) {
                final profile = entry.value;

                final photo =
                    (profile['photo_url'] ?? '').toString();

                final frameId =
                    (profile['selected_frame'] ?? '').toString();

                return ListTile(
                  leading: _withVipFrame(
                    frameId: frameId,
                    size: 42,
                    child: CircleAvatar(
                      radius: 21,
                      backgroundColor: brightGreen,
                      backgroundImage: photo.isNotEmpty
                          ? NetworkImage(photo)
                          : null,
                      child: photo.isEmpty
                          ? const Icon(
                              Icons.person,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                  title: Text(
                    (profile['display_name'] ?? 'User').toString(),
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: _buildIdWithFrame(
                    (profile['public_id'] ?? '—').toString(),
                    frameId,
                  ),
                  trailing: Text(
                    'Seat ${entry.key}',
                    style: const TextStyle(color: Colors.white60),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showUserProfile(profile);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  void _showRoomInformation() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: mainGreen,
          title: const Text(
            'Room Information',
            style: TextStyle(color: brightGreen),
          ),
          content: Text(
            'Room: ${widget.roomName}\n'
            'Room ID: $_roomID\n'
            'Microphone Seats: ${micSeats.length}\n'
            'Status: ${_roomConnected ? 'Connected' : 'Disconnected'}',
            style: const TextStyle(
              color: Colors.white,
              height: 1.7,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _exitRoom() async {
    if (_leaving) return;

    setState(() => _leaving = true);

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
      debugPrint('Leave room error: $e');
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
    _chatController.dispose();
    _chatScrollController.dispose();

    unawaited(RoomDataService.instance.leaveSeat(_roomID));
    unawaited(ZegoService.instance.leaveRoom());

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rows = (micSeats.length / 4).ceil();

    final seatGridHeight =
        (rows * 104.0).clamp(104.0, 780.0).toDouble();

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
                padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _openMyProfile,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.13),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              _withVipFrame(
                                frameId: _displaySelectedFrame,
                                size: 42,
                                child: CircleAvatar(
                                  radius: 21,
                                  backgroundColor: brightGreen,
                                  backgroundImage:
                                      _displayPhotoUrl.isNotEmpty
                                          ? NetworkImage(_displayPhotoUrl)
                                          : null,
                                  child: _displayPhotoUrl.isEmpty
                                      ? const Icon(
                                          Icons.person,
                                          color: Colors.white,
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _displayUserName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    _buildIdWithFrame(
                                      _displayUserId,
                                      _displaySelectedFrame,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.badge_outlined,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _leaving ? null : _exitRoom,
                      icon: const Icon(
                        Icons.power_settings_new,
                        color: Colors.white,
                        size: 29,
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 7,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.emoji_events,
                      color: Colors.amber,
                      size: 24,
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

                      final photoUrl =
                          (profile?['photo_url'] ?? '').toString();

                      final frameId =
                          (profile?['selected_frame'] ?? '').toString();

                      return GestureDetector(
                        onTap: () => _toggleMicrophone(index),
                        child: ValueListenableBuilder<Set<String>>(
                          valueListenable:
                              ZegoService.instance.speakingUserIds,
                          builder: (context, speakingIds, child) {
                            final isSpeaking = occupantId != null &&
                                speakingIds.contains(occupantId);

                            final avatar = AnimatedContainer(
                              duration: const Duration(
                                milliseconds: 180,
                              ),
                              width: 54,
                              height: 54,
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
                                              .withOpacity(0.8),
                                          blurRadius: 15,
                                          spreadRadius: 3,
                                        ),
                                      ]
                                    : [],
                              ),
                              child: profile == null
                                  ? const Icon(
                                      Icons.add,
                                      color: Colors.white70,
                                      size: 30,
                                    )
                                  : photoUrl.isNotEmpty
                                      ? ClipOval(
                                          child: Image.network(
                                            photoUrl,
                                            width: 54,
                                            height: 54,
                                            fit: BoxFit.cover,
                                            errorBuilder: (
                                              context,
                                              error,
                                              stackTrace,
                                            ) {
                                              return const Icon(
                                                Icons.person,
                                                color: Colors.white,
                                              );
                                            },
                                          ),
                                        )
                                      : const Icon(
                                          Icons.person,
                                          color: Colors.white,
                                          size: 28,
                                        ),
                            );

                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    if (profile != null) {
                                      _showUserProfile(profile);
                                    } else {
                                      _toggleMicrophone(index);
                                    }
                                  },
                                  child: _withVipFrame(
                                    frameId: frameId,
                                    size: 54,
                                    child: avatar,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: profile == null
                                      ? null
                                      : () => _showUserProfile(profile),
                                  child: Text(
                                    profile == null
                                        ? 'Seat $seatNumber'
                                        : (name.isEmpty ? 'User' : name),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isSpeaking
                                          ? brightGreen
                                          : Colors.white,
                                      fontSize: 10,
                                      fontWeight: isMine || isSpeaking
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                                if (profile != null) ...[
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.monetization_on,
                                        color: Colors.amber,
                                        size: 10,
                                      ),
                                      Text(
                                        (profile['coin_balance'] ?? 0)
                                            .toString(),
                                        style: const TextStyle(
                                          color: Colors.amber,
                                          fontSize: 8,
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
                  vertical: 5,
                ),
                child: Row(
                  children: [
                    tabButton('All', 0),
                    const SizedBox(width: 24),
                    tabButton('Message', 1),
                    const SizedBox(width: 24),
                    tabButton('Gift', 2),
                  ],
                ),
              ),

              Expanded(
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      controller: _chatScrollController,
                      padding: const EdgeInsets.fromLTRB(
                        14, 10, 65, 12,
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          if (selectedTab == 0 ||
                              selectedTab == 1) ...[
                            _buildWelcomeMessage(),
                            const SizedBox(height: 15),
                            _buildHostMessage(),
                          ],
                          if (selectedTab == 0 ||
                              selectedTab == 2) ...[
                            const SizedBox(height: 10),
                            ..._messages.map(
                              (message) => _buildChatMessage(message),
                            ),
                          ],
                          if (selectedTab == 1 && _messages.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(20),
                              child: Text(
                                'এখনো কোনো মেসেজ নেই।',
                                style: TextStyle(
                                  color: Colors.white60,
                                ),
                              ),
                            ),
                          if (selectedTab == 2 && _messages.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(20),
                              child: Text(
                                'এখনো কোনো গিফট নেই।',
                                style: TextStyle(
                                  color: Colors.white60,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    Positioned(
                      right: 4,
                      top: 70,
                      child: Column(
                        children: [
                          IconButton(
                            onPressed: _openGiftDialog,
                            icon: const Text(
                              '🎁',
                              style: TextStyle(fontSize: 33),
                            ),
                          ),
                          const SizedBox(height: 12),
                          IconButton(
                            onPressed: () {
                              showMessage(
                                'Treasure Chest এখনো যুক্ত করা হয়নি।',
                              );
                            },
                            icon: const Text(
                              '💎',
                              style: TextStyle(fontSize: 31),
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
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF002A1B),
                  border: Border(
                    top: BorderSide(
                      color: brightGreen.withOpacity(0.25),
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    bottomButton(
                      Icons.sentiment_satisfied_alt,
                      'Hi',
                      _sendHi,
                    ),
                    bottomButton(
                      Icons.chat,
                      '',
                      _openChat,
                    ),
                    bottomButton(
                      Icons.sports_esports,
                      '',
                      _openGames,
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
                          : Icons.mic_none,
                      '',
                      _toggleSound,
                    ),
                    bottomButton(
                      Icons.apps,
                      '',
                      _openMoreOptions,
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

  Widget _buildWelcomeMessage() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CircleAvatar(
          radius: 19,
          backgroundColor: brightGreen,
          child: Icon(
            Icons.volume_up,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Welcome to Fresh Live! '
              'Please respect each other and chat kindly!',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHostMessage() {
    return const Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: brightGreen,
          child: Icon(
            Icons.person,
            color: Colors.white,
          ),
        ),
        SizedBox(width: 9),
        Text(
          'Fresh Live Host',
          style: TextStyle(
            color: Colors.white,
            fontSize: 15,
          ),
        ),
      ],
    );
  }

  Widget _buildChatMessage(Map<String, String> message) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 9),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message['name'] ?? 'User',
            style: const TextStyle(
              color: brightGreen,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message['message'] ?? '',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget tabButton(String title, int index) {
    final selected = selectedTab == index;

    return GestureDetector(
      onTap: () {
        setState(() => selectedTab = index);
      },
      child: Container(
        padding: const EdgeInsets.only(bottom: 5),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? brightGreen : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white60,
            fontSize: 15,
            fontWeight:
                selected ? FontWeight.bold : FontWeight.normal,
          ),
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
        width: label == 'Hi' ? 75 : 49,
        height: 48,
        decoration: BoxDecoration(
          color: highlight
              ? brightGreen.withOpacity(0.25)
              : Colors.white.withOpacity(0.10),
          shape: label == 'Hi'
              ? BoxShape.rectangle
              : BoxShape.circle,
          borderRadius:
              label == 'Hi' ? BorderRadius.circular(25) : null,
          border: Border.all(
            color: highlight
                ? brightGreen.withOpacity(0.7)
                : Colors.white24,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 22),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 3),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
