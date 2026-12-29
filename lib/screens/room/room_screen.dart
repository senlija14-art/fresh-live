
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
  bool _roomLocked = false;
  bool _muted = false;
  int _roomSeatCount = 12;

  int? _mySeat;

  String _displayUserId = 'Loading...';
  String _displayUserName = 'Fresh Live User';
  String _displayCoverPhoto = '';
  String _displayPhotoUrl = '';
  String _displaySelectedFrame = '';
  String _roomAnnouncement = '';
  String _displayRoomName = '';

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
  StreamSubscription<List<Map<String, dynamic>>>?
      _chatSubscription;
  StreamSubscription<List<Map<String, dynamic>>>?
      _settingsSubscription;
  StreamSubscription<List<Map<String, dynamic>>>?
      _redPacketSubscription;
  StreamSubscription<List<Map<String, dynamic>>>?
      _treasureSubscription;
  StreamSubscription<List<Map<String, dynamic>>>?
      _gameSubscription;
  StreamSubscription<List<Map<String, dynamic>>>?
      _pkSubscription;
  StreamSubscription<List<Map<String, dynamic>>>?
      _musicSubscription;

  Map<int, Map<String, dynamic>> _seatProfiles = {};

  List<Map<String, dynamic>> _redPackets = [];
  List<Map<String, dynamic>> _treasures = [];
  List<Map<String, dynamic>> _games = [];
  List<Map<String, dynamic>> _pkSessions = [];
  List<Map<String, dynamic>> _musicQueue = [];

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
    _displayRoomName = widget.roomName.trim().isEmpty
        ? 'Fresh Live'
        : widget.roomName.trim();

    _roomSeatCount = _normalizeSeatCount(widget.seatCount);
    micSeats = List<bool>.filled(_roomSeatCount, false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCurrentProfile();
      _connectToRoom();
      _loadRoomSeats();
      _watchRoomSeats();
      _watchRoomMessages();
      _watchRoomSettings();
      _watchRedPackets();
      _watchTreasures();
      _watchGames();
      _watchPkSessions();
      _watchMusicQueue();
      _loadRoomSettings();
    });
  }

  int _normalizeSeatCount(int value) {
    const allowed = [8, 10, 12, 16, 20, 25, 30];
    return allowed.contains(value) ? value : 12;
  }

  int _seatCountFromRoomMode(dynamic value) {
    final mode = (value ?? '').toString().trim().toLowerCase();
    final match = RegExp(r'^seats:(8|10|12|16|20|25|30)$').firstMatch(mode);
    return match == null ? _roomSeatCount : int.parse(match.group(1)!);
  }

  void _applyRoomSeatCount(int count) {
    final safeCount = _normalizeSeatCount(count);
    if (!mounted) return;
    setState(() {
      _roomSeatCount = safeCount;
      micSeats = List<bool>.generate(
        safeCount,
        (index) => _seatProfiles[index + 1]?['user_id'] ==
            RoomDataService.instance.currentUserId,
      );
      final myEntry = _seatProfiles.entries.where((entry) =>
          entry.key <= safeCount &&
          entry.value['user_id'] == RoomDataService.instance.currentUserId);
      _mySeat = myEntry.isEmpty ? null : myEntry.first.key - 1;
    });
  }

  Widget _withVipFrame({
    required String frameId,
    required double size,
    required Widget child,
  }) {
    if (frameId.trim().isEmpty) return child;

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

      final user = Supabase.instance.client.auth.currentUser;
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
            (profile['display_name'] ?? 'Fresh Live User').toString();

        _displayCoverPhoto =
            (profile['cover_photo_url'] ?? '').toString();

        _displayPhotoUrl =
            (profile['photo_url'] ?? '').toString();

        _displaySelectedFrame =
            (profile['selected_frame'] ?? '').toString();

        _displayCoins = int.tryParse(
              (profile['coin_balance'] ?? 100000).toString(),
            ) ??
            100000;

        _displaySendingLevel = int.tryParse(
              (profile['sending_level'] ?? 0).toString(),
            ) ??
            0;

        _displayReceivingLevel = int.tryParse(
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

      final user = Supabase.instance.client.auth.currentUser;

      if (user == null) {
        throw Exception('প্রথমে Google দিয়ে লগইন করুন।');
      }

      final room = await RoomDataService.instance.getLiveRoom(_roomID);
      final savedRoomName = (room?['room_name'] ?? '').toString().trim();
      if (savedRoomName.isNotEmpty && mounted) {
        setState(() {
          _displayRoomName = savedRoomName;
        });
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
          _roomSeatCount,
          (index) => updated[index + 1]?['user_id'] == myId,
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
      final permission = await Permission.microphone.request();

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
    final user = Supabase.instance.client.auth.currentUser;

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

  Widget _profileActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 17, color: brightGreen),
      label: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: brightGreen,
        side: BorderSide(color: brightGreen.withOpacity(0.55)),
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
        border: Border.all(color: color.withOpacity(0.55)),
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
                  border: Border.all(color: color.withOpacity(0.65)),
                ),
                child: Icon(icon, color: Colors.white, size: 23),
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
        final row = await Supabase.instance.client
            .from('user_public_ids')
            .select('public_id')
            .eq('user_id', userId)
            .maybeSingle();

        publicId =
            row == null ? '—' : row['public_id'].toString();
      } catch (_) {
        publicId = '—';
      }
    }

    final myId = RoomDataService.instance.currentUserId;
    final isSelf = myId == userId;

    var canManage = false;
    var isMuted = false;
    var following = false;

    if (!isSelf && myId != null) {
      try {
        canManage =
            await RoomDataService.instance.canManageRoom(_roomID);

        following =
            await RoomDataService.instance.isFollowing(userId);

        if (canManage) {
          final muted =
              await RoomDataService.instance.getMutedUsers(_roomID);
          isMuted = muted.contains(userId);
        }
      } catch (e) {
        debugPrint('Profile status error: $e');
      }
    }

    if (!mounted) return;

    final name =
        (profile['display_name'] ?? 'Fresh Live User').toString();
    final photo = (profile['photo_url'] ?? '').toString();
    final frameId =
        (profile['selected_frame'] ?? '').toString();

    final sendingLevel =
        int.tryParse((profile['sending_level'] ?? 0).toString()) ?? 0;
    final receivingLevel =
        int.tryParse((profile['receiving_level'] ?? 0).toString()) ?? 0;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Container(
            constraints: BoxConstraints(
              maxHeight:
                  MediaQuery.of(sheetContext).size.height * 0.92,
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
                  _withVipFrame(
                    frameId: frameId,
                    size: 126,
                    child: CircleAvatar(
                      radius: 54,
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
                      color: darkGreen,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: brightGreen),
                    ),
                    child: _buildIdWithFrame(publicId, frameId),
                  ),
                  const SizedBox(height: 15),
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
                  const SizedBox(height: 18),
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
                          icon: following
                              ? Icons.person_remove
                              : Icons.person_add_alt_1,
                          label: following ? 'Following' : 'Follow',
                          onTap: () async {
                            Navigator.pop(sheetContext);
                            await _toggleFollow(userId, following);
                          },
                        ),
                        _profileBottomIcon(
                          icon: Icons.waving_hand,
                          label: 'Hi',
                          color: const Color(0xFFFFD166),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _sendHiToUser(name);
                          },
                        ),
                        _profileBottomIcon(
                          icon: Icons.alternate_email,
                          label: 'Mention',
                          color: const Color(0xFF75C8FF),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _openChat(initialText: '@$name ');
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
                    if (canManage)
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _profileActionButton(
                            icon: isMuted
                                ? Icons.volume_up
                                : Icons.volume_off,
                            label:
                                isMuted ? 'Unmute User' : 'Mute User',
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

  Future<void> _toggleFollow(
    String userId,
    bool currentlyFollowing,
  ) async {
    try {
      if (currentlyFollowing) {
        await RoomDataService.instance.unfollowUser(userId);
        showMessage('Unfollow করা হয়েছে।');
      } else {
        await RoomDataService.instance.followUser(userId);
        showMessage('Follow করা হয়েছে।');
      }
    } catch (e) {
      showMessage('Follow পরিবর্তন করা যায়নি: $e');
    }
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
      if (mounted) showMessage('Mute পরিবর্তন হয়নি: $e');
    }
  }

  Future<void> _blockRoomUser(
    String userId,
    String name,
  ) async {
    final confirmed = await _confirm(
      'রুম থেকে Block করবেন?',
      '$name-কে শুধু এই রুমে ব্লক করা হবে।',
    );

    if (confirmed != true) return;

    try {
      await RoomDataService.instance.blockRoomMember(
        roomId: _roomID,
        userId: userId,
      );
      await _loadRoomSeats();
      if (mounted) showMessage('$name-কে এই রুমে Block করা হয়েছে।');
    } catch (e) {
      if (mounted) showMessage('Block করা যায়নি: $e');
    }
  }

  Future<void> _makeRoomAdmin(
    String userId,
    String name,
  ) async {
    final confirmed = await _confirm(
      'Make Admin',
      '$name-কে এই রুমের Admin করবেন?',
    );

    if (confirmed != true) return;

    try {
      await RoomDataService.instance.setRoomAdmin(
        roomId: _roomID,
        userId: userId,
        makeAdmin: true,
      );
      if (mounted) showMessage('$name এখন এই রুমের Admin।');
    } catch (e) {
      if (mounted) showMessage('Admin করা যায়নি: $e');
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
      if (mounted) showMessage('$name-কে এই রুমের VIP করা হয়েছে।');
    } catch (e) {
      if (mounted) showMessage('VIP করা যায়নি: $e');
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
      if (mounted) showMessage('$name-এর বিরুদ্ধে রিপোর্ট পাঠানো হয়েছে।');
    } catch (e) {
      if (mounted) showMessage('রিপোর্ট পাঠানো যায়নি: $e');
    }
  }

  Future<bool?> _confirm(String title, String message) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: mainGreen,
          title: Text(title, style: const TextStyle(color: Colors.white)),
          content: Text(
            message,
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );
  }

  // ---------------- CHAT: SUPABASE REALTIME ----------------

  void _watchRoomMessages() {
    _chatSubscription?.cancel();

    _chatSubscription =
        RoomDataService.instance.watchRoomMessages(_roomID).listen(
      (rows) {
        if (!mounted) return;

        final loaded = rows.map((row) {
          return {
            'name': (row['display_name'] ?? 'User').toString(),
            'message': (row['message'] ?? '').toString(),
          };
        }).toList();

        setState(() {
          _messages
            ..clear()
            ..addAll(loaded);
        });

        _scrollChatToBottom();
      },
      onError: (error) {
        debugPrint('Chat realtime error: $error');
      },
    );
  }

  void _sendHi() {
    _sendHiToUser(_displayUserName);
  }

  Future<void> _sendHiToUser(String senderName) async {
    try {
      await RoomDataService.instance.sendRoomHi(
        roomId: _roomID,
        displayName: _displayUserName,
      );
      if (mounted) showMessage('Hi পাঠানো হয়েছে।');
    } catch (e) {
      if (mounted) showMessage('Hi পাঠানো যায়নি: $e');
    }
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
                    hintStyle: const TextStyle(color: Colors.white54),
                    filled: true,
                    fillColor: darkGreen,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: IconButton(
                      onPressed: () async {
                        await _sendChatMessage();
                        if (sheetContext.mounted) {
                          Navigator.pop(sheetContext);
                        }
                      },
                      icon: const Icon(
                        Icons.send,
                        color: brightGreen,
                      ),
                    ),
                  ),
                  onSubmitted: (_) async {
                    await _sendChatMessage();
                    if (sheetContext.mounted) {
                      Navigator.pop(sheetContext);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _sendChatMessage() async {
    final message = _chatController.text.trim();
    if (message.isEmpty) return;

    try {
      await RoomDataService.instance.sendRoomMessage(
        roomId: _roomID,
        message: message,
        displayName: _displayUserName,
      );

      _chatController.clear();
    } catch (e) {
      if (mounted) showMessage('মেসেজ পাঠানো যায়নি: $e');
    }
  }

  void _scrollChatToBottom() {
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

  // ---------------- ROOM SETTINGS ----------------

  Future<void> _loadRoomSettings() async {
    try {
      final settings =
          await RoomDataService.instance.getRoomSettings(_roomID);

      if (settings == null || !mounted) return;

      final savedSeatCount = _seatCountFromRoomMode(settings['room_mode']);
      setState(() {
        _roomLocked = settings['is_locked'] == true;
        _roomAnnouncement =
            (settings['announcement'] ?? '').toString();
        _roomSeatCount = savedSeatCount;
        micSeats = List<bool>.generate(
          savedSeatCount,
          (index) => _seatProfiles[index + 1]?['user_id'] ==
              RoomDataService.instance.currentUserId,
        );
      });
    } catch (e) {
      debugPrint('Room settings loading error: $e');
    }
  }

  void _watchRoomSettings() {
    _settingsSubscription?.cancel();

    _settingsSubscription =
        RoomDataService.instance.watchRoomSettings(_roomID).listen(
      (rows) {
        if (rows.isEmpty || !mounted) return;

        final settings = rows.first;
        final savedSeatCount = _seatCountFromRoomMode(settings['room_mode']);
        setState(() {
          _roomLocked = settings['is_locked'] == true;
          _roomAnnouncement =
              (settings['announcement'] ?? '').toString();
          _roomSeatCount = savedSeatCount;
          micSeats = List<bool>.generate(
            savedSeatCount,
            (index) => _seatProfiles[index + 1]?['user_id'] ==
                RoomDataService.instance.currentUserId,
          );
        });
      },
      onError: (error) {
        debugPrint('Room settings realtime error: $error');
      },
    );
  }

  Future<void> _updateSettings({
    String? roomMode,
    String? theme,
    String? background,
    String? announcement,
    bool? isLocked,
  }) async {
    try {
      await RoomDataService.instance.updateRoomSettings(
        roomId: _roomID,
        roomMode: roomMode,
        theme: theme,
        background: background,
        announcement: announcement,
        isLocked: isLocked,
      );

      await _loadRoomSettings();

      if (mounted) showMessage('Room Settings আপডেট হয়েছে।');
    } catch (e) {
      if (mounted) showMessage('Settings আপডেট হয়নি: $e');
    }
  }

  Future<void> _openRoomMode() async {
    final manager =
        await RoomDataService.instance.canManageRoom(_roomID);
    if (!mounted) return;
    if (!manager) {
      showMessage('শুধু Room Owner বা Admin সিটের সংখ্যা পরিবর্তন করতে পারবেন।');
      return;
    }

    const options = [8, 10, 12, 16, 20, 25, 30];
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: mainGreen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
              const SizedBox(height: 16),
              const Text(
                'Room Mode — Seat Settings',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'বর্তমানে $_roomSeatCount টি সিট খোলা আছে',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.15,
                children: options.map((count) {
                  final active = count == _roomSeatCount;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(sheetContext, count),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active ? brightGreen : Colors.white10,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: active ? brightGreen : Colors.white24,
                        ),
                      ),
                      child: Text(
                        '$count টি সিট',
                        style: TextStyle(
                          color: active ? darkGreen : Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected == null || selected == _roomSeatCount) return;

    try {
      final occupied = await RoomDataService.instance.getRoomSeats(_roomID);
      final overflow = occupied.where((row) {
        final number = int.tryParse(row['seat_number'].toString()) ?? 0;
        return number > selected;
      }).toList();

      if (overflow.isNotEmpty) {
        if (mounted) {
          showMessage('আগে $selected নম্বরের বেশি সিটে থাকা সদস্যদের সিট খালি করুন।');
        }
        return;
      }

      await RoomDataService.instance.updateRoomSettings(
        roomId: _roomID,
        roomMode: 'seats:$selected',
      );
      _applyRoomSeatCount(selected);
      if (mounted) showMessage('রুমে এখন $selected টি সিট খোলা আছে।');
    } catch (e) {
      if (mounted) showMessage('সিটের সংখ্যা পরিবর্তন হয়নি: $e');
    }
  }

  Future<void> _openRoomTheme() async {
    final selected = await _selectOption(
      'Room Theme',
      ['Green', 'Dark Green', 'Forest', 'Emerald'],
    );

    if (selected == null) return;

    await _updateSettings(theme: selected);
  }

  Future<String?> _selectOption(
    String title,
    List<String> options,
  ) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: mainGreen,
      builder: (sheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ...options.map(
                (option) => ListTile(
                  title: Text(
                    option,
                    style: const TextStyle(color: Colors.white),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: brightGreen,
                  ),
                  onTap: () => Navigator.pop(sheetContext, option),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _toggleRoomLock() async {
    final manager =
        await RoomDataService.instance.canManageRoom(_roomID);

    if (!manager) {
      showMessage('শুধু Room Owner বা Admin রুম Lock করতে পারবেন।');
      return;
    }

    await _updateSettings(isLocked: !_roomLocked);
  }

  Future<void> _editAnnouncement() async {
    final controller =
        TextEditingController(text: _roomAnnouncement);

    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: mainGreen,
          title: const Text(
            'Room Announcement',
            style: TextStyle(color: Colors.white),
          ),
          content: TextField(
            controller: controller,
            maxLines: 4,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Announcement লিখুন',
              hintStyle: TextStyle(color: Colors.white54),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                controller.text.trim(),
              ),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (value == null) return;
    await _updateSettings(announcement: value);
  }

  Future<void> _openRoomSettings() async {
    final manager =
        await RoomDataService.instance.canManageRoom(_roomID);

    if (!mounted) return;

    if (!manager) {
      showMessage('শুধু Room Owner বা Admin Settings পরিবর্তন করতে পারবেন।');
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: mainGreen,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Room Settings',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.home_work, color: brightGreen),
                title: const Text(
                  'Room Mode',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _openRoomMode();
                },
              ),
              ListTile(
                leading: const Icon(Icons.style, color: brightGreen),
                title: const Text(
                  'Room Theme',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _openRoomTheme();
                },
              ),
              ListTile(
                leading: const Icon(Icons.lock, color: brightGreen),
                title: Text(
                  _roomLocked ? 'Unlock Room' : 'Lock Room',
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _toggleRoomLock();
                },
              ),
              ListTile(
                leading: const Icon(Icons.campaign, color: brightGreen),
                title: const Text(
                  'Announcement',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _editAnnouncement();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // ---------------- RED PACK ----------------

  void _watchRedPackets() {
    _redPacketSubscription?.cancel();

    _redPacketSubscription =
        RoomDataService.instance.watchRoomRedPackets(_roomID).listen(
      (rows) {
        if (!mounted) return;
        setState(() => _redPackets = rows);
      },
      onError: (error) {
        debugPrint('Red packet realtime error: $error');
      },
    );
  }

  Future<void> _openRedPack() async {
    final manager =
        await RoomDataService.instance.canManageRoom(_roomID);

    if (!mounted) return;

    if (manager) {
      final action = await _selectOption(
        'Red Pack',
        ['Create Red Pack', 'View Red Packs'],
      );

      if (action == 'Create Red Pack') {
        await _createRedPack();
      } else if (action == 'View Red Packs') {
        await _showRedPacks();
      }
    } else {
      await _showRedPacks();
    }
  }

  Future<void> _createRedPack() async {
    final coinsController = TextEditingController();
    final claimsController = TextEditingController(text: '5');
    final messageController = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: mainGreen,
          title: const Text(
            'Create Red Pack',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogField(coinsController, 'Total Coins', number: true),
              const SizedBox(height: 10),
              _dialogField(claimsController, 'Number of Claims', number: true),
              const SizedBox(height: 10),
              _dialogField(messageController, 'Message'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, {
                  'coins': coinsController.text.trim(),
                  'claims': claimsController.text.trim(),
                  'message': messageController.text.trim(),
                });
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );

    coinsController.dispose();
    claimsController.dispose();
    messageController.dispose();

    if (result == null) return;

    final coins = int.tryParse(result['coins'] ?? '');
    final claims = int.tryParse(result['claims'] ?? '');

    if (coins == null || coins <= 0 ||
        claims == null || claims <= 0) {
      showMessage('সঠিক Coin এবং Claim সংখ্যা লিখুন।');
      return;
    }

    try {
      await RoomDataService.instance.createRedPacket(
        roomId: _roomID,
        totalCoins: coins,
        totalClaims: claims,
        message: result['message'] ?? '',
      );

      if (mounted) showMessage('Red Pack তৈরি হয়েছে।');
    } catch (e) {
      if (mounted) showMessage('Red Pack তৈরি হয়নি: $e');
    }
  }

  Future<void> _showRedPacks() async {
    try {
      final rows =
          await RoomDataService.instance.getRoomRedPackets(_roomID);

      if (!mounted) return;

      showModalBottomSheet(
        context: context,
        backgroundColor: mainGreen,
        builder: (sheetContext) {
          if (rows.isEmpty) {
            return const SafeArea(
              child: Padding(
                padding: EdgeInsets.all(25),
                child: Text(
                  'এখনো কোনো Red Pack নেই।',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            );
          }

          return SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Room Red Packs',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ...rows.map((packet) {
                  final id = (packet['id'] ?? '').toString();
                  final coins =
                      (packet['remaining_coins'] ??
                              packet['total_coins'] ??
                              '?')
                          .toString();

                  return ListTile(
                    leading: const Icon(
                      Icons.card_giftcard,
                      color: Colors.redAccent,
                    ),
                    title: Text(
                      (packet['message'] ?? 'Red Pack').toString(),
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: Text(
                      'Coins: $coins',
                      style: const TextStyle(color: Colors.white60),
                    ),
                    trailing: const Icon(
                      Icons.redeem,
                      color: brightGreen,
                    ),
                    onTap: id.isEmpty
                        ? null
                        : () async {
                            Navigator.pop(sheetContext);
                            await _claimRedPack(id);
                          },
                  );
                }),
              ],
            ),
          );
        },
      );
    } catch (e) {
      if (mounted) showMessage('Red Pack লোড হয়নি: $e');
    }
  }

  Future<void> _claimRedPack(String packetId) async {
    try {
      final result =
          await RoomDataService.instance.claimRedPacket(packetId);

      if (mounted) {
        showMessage('Red Pack Claim সফল হয়েছে: ${result.toString()}');
      }
    } catch (e) {
      if (mounted) showMessage('Red Pack Claim হয়নি: $e');
    }
  }

  // ---------------- TREASURE CHEST ----------------

  void _watchTreasures() {
    _treasureSubscription?.cancel();

    _treasureSubscription =
        RoomDataService.instance.watchRoomTreasureChests(_roomID).listen(
      (rows) {
        if (!mounted) return;
        setState(() => _treasures = rows);
      },
      onError: (error) {
        debugPrint('Treasure realtime error: $error');
      },
    );
  }

  Future<void> _openTreasure() async {
    final manager =
        await RoomDataService.instance.canManageRoom(_roomID);

    if (!mounted) return;

    if (manager) {
      final action = await _selectOption(
        'Treasure Chest',
        ['Create Treasure', 'View Treasures'],
      );

      if (action == 'Create Treasure') {
        await _createTreasure();
      } else if (action == 'View Treasures') {
        await _showTreasures();
      }
    } else {
      await _showTreasures();
    }
  }

  Future<void> _createTreasure() async {
    final coinsController = TextEditingController();
    final winnersController = TextEditingController(text: '5');

    final result = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: mainGreen,
          title: const Text(
            'Create Treasure',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogField(coinsController, 'Total Coins', number: true),
              const SizedBox(height: 10),
              _dialogField(winnersController, 'Number of Winners', number: true),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, [
                coinsController.text.trim(),
                winnersController.text.trim(),
              ]),
              child: const Text('Create'),
            ),
          ],
        );
      },
    );

    coinsController.dispose();
    winnersController.dispose();

    if (result == null) return;

    final coins = int.tryParse(result[0]);
    final winners = int.tryParse(result[1]);

    if (coins == null || coins <= 0 ||
        winners == null || winners <= 0) {
      showMessage('সঠিক Coin এবং Winner সংখ্যা লিখুন।');
      return;
    }

    try {
      await RoomDataService.instance.createTreasureChest(
        roomId: _roomID,
        totalCoins: coins,
        totalWinners: winners,
      );

      if (mounted) showMessage('Treasure Chest তৈরি হয়েছে।');
    } catch (e) {
      if (mounted) showMessage('Treasure তৈরি হয়নি: $e');
    }
  }

  Future<void> _showTreasures() async {
    try {
      final rows =
          await RoomDataService.instance.getRoomTreasureChests(_roomID);

      if (!mounted) return;

      showModalBottomSheet(
        context: context,
        backgroundColor: mainGreen,
        builder: (sheetContext) {
          if (rows.isEmpty) {
            return const SafeArea(
              child: Padding(
                padding: EdgeInsets.all(25),
                child: Text(
                  'এখনো কোনো Treasure নেই।',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            );
          }

          return SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Treasure Chests',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ...rows.map((chest) {
                  final id = (chest['id'] ?? '').toString();

                  return ListTile(
                    leading: const Text('💎', style: TextStyle(fontSize: 25)),
                    title: Text(
                      'Treasure Chest',
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: Text(
                      'Coins: ${(chest['remaining_coins'] ?? chest['total_coins'] ?? '?')}',
                      style: const TextStyle(color: Colors.white60),
                    ),
                    trailing: const Icon(
                      Icons.redeem,
                      color: brightGreen,
                    ),
                    onTap: id.isEmpty
                        ? null
                        : () async {
                            Navigator.pop(sheetContext);
                            await _claimTreasure(id);
                          },
                  );
                }),
              ],
            ),
          );
        },
      );
    } catch (e) {
      if (mounted) showMessage('Treasure লোড হয়নি: $e');
    }
  }

  Future<void> _claimTreasure(String id) async {
    try {
      final result =
          await RoomDataService.instance.claimTreasureChest(id);

      if (mounted) {
        showMessage('Treasure Claim সফল হয়েছে: ${result.toString()}');
      }
    } catch (e) {
      if (mounted) showMessage('Treasure Claim হয়নি: $e');
    }
  }

  // ---------------- ROOM GAMES ----------------

  void _watchGames() {
    _gameSubscription?.cancel();

    _gameSubscription =
        RoomDataService.instance.watchRoomGames(_roomID).listen(
      (rows) {
        if (!mounted) return;
        setState(() => _games = rows);
      },
      onError: (error) {
        debugPrint('Games realtime error: $error');
      },
    );
  }

  Future<void> _openGames() async {
    final games = [
      {'name': 'Ludo', 'type': 'ludo', 'icon': Icons.casino},
      {'name': 'Quiz', 'type': 'quiz', 'icon': Icons.quiz},
      {'name': 'Lucky Wheel', 'type': 'lucky_wheel', 'icon': Icons.cyclone},
      {'name': 'Guess Number', 'type': 'guess_number', 'icon': Icons.numbers},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: mainGreen,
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
                        _createOrJoinGame(
                          game['type'] as String,
                          game['name'] as String,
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

  Future<void> _createOrJoinGame(
    String gameType,
    String gameName,
  ) async {
    try {
      final existing =
          await RoomDataService.instance.getRoomGames(_roomID);

      final active = existing.where((game) {
        return (game['game_type'] ?? '').toString() == gameType &&
            (game['status'] ?? 'active').toString() == 'active';
      }).toList();

      if (active.isNotEmpty) {
        final gameId = active.first['id'].toString();
        await RoomDataService.instance.joinRoomGame(gameId);

        if (mounted) showMessage('$gameName গেমে যোগ দিয়েছেন।');
      } else {
        await RoomDataService.instance.createRoomGame(
          roomId: _roomID,
          gameType: gameType,
        );

        if (mounted) {
          showMessage('$gameName গেম সেশন তৈরি হয়েছে।');
        }
      }
    } catch (e) {
      if (mounted) showMessage('$gameName গেম চালু হয়নি: $e');
    }
  }

  // ---------------- PK ----------------

  void _watchPkSessions() {
    _pkSubscription?.cancel();

    _pkSubscription =
        RoomDataService.instance.watchRoomPkSessions(_roomID).listen(
      (rows) {
        if (!mounted) return;
        setState(() => _pkSessions = rows);
      },
      onError: (error) {
        debugPrint('PK realtime error: $error');
      },
    );
  }

  Future<void> _openPk() async {
    final manager =
        await RoomDataService.instance.canManageRoom(_roomID);

    if (!mounted) return;

    if (!manager) {
      showMessage('শুধু Room Owner বা Admin PK শুরু করতে পারবেন।');
      return;
    }

    final confirmed = await _confirm(
      'Start Room PK',
      'এই রুমের জন্য নতুন PK সেশন শুরু করবেন?',
    );

    if (confirmed != true) return;

    try {
      await RoomDataService.instance.createRoomPk(
        roomId: _roomID,
      );

      if (mounted) showMessage('PK সেশন তৈরি হয়েছে।');
    } catch (e) {
      if (mounted) showMessage('PK শুরু হয়নি: $e');
    }
  }

  // ---------------- MUSIC QUEUE ----------------

  void _watchMusicQueue() {
    _musicSubscription?.cancel();

    _musicSubscription =
        RoomDataService.instance.watchRoomMusicQueue(_roomID).listen(
      (rows) {
        if (!mounted) return;
        setState(() => _musicQueue = rows);
      },
      onError: (error) {
        debugPrint('Music realtime error: $error');
      },
    );
  }

  Future<void> _openMusic() async {
    final titleController = TextEditingController();
    final artistController = TextEditingController();
    final urlController = TextEditingController();

    final result = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: mainGreen,
          title: const Text(
            'Add Room Music',
            style: TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogField(titleController, 'Song Title'),
                const SizedBox(height: 10),
                _dialogField(artistController, 'Artist'),
                const SizedBox(height: 10),
                _dialogField(urlController, 'Audio URL'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, [
                titleController.text.trim(),
                artistController.text.trim(),
                urlController.text.trim(),
              ]),
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    titleController.dispose();
    artistController.dispose();
    urlController.dispose();

    if (result == null) return;

    if (result.any((value) => value.isEmpty)) {
      showMessage('Song Title, Artist এবং Audio URL লিখুন।');
      return;
    }

    final uri = Uri.tryParse(result[2]);
    if (uri == null || !uri.hasScheme) {
      showMessage('সঠিক Audio URL দিন।');
      return;
    }

    try {
      await RoomDataService.instance.addRoomMusic(
        roomId: _roomID,
        title: result[0],
        artist: result[1],
        audioUrl: result[2],
      );

      if (mounted) showMessage('Music Queue-তে যোগ হয়েছে।');
    } catch (e) {
      if (mounted) showMessage('Music যোগ হয়নি: $e');
    }
  }

  Future<void> _showMusicQueue() async {
    try {
      final rows =
          await RoomDataService.instance.getRoomMusicQueue(_roomID);

      if (!mounted) return;

      showModalBottomSheet(
        context: context,
        backgroundColor: mainGreen,
        builder: (sheetContext) {
          if (rows.isEmpty) {
            return const SafeArea(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Music Queue খালি।',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            );
          }

          return SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Music Queue',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ...rows.map(
                  (song) => ListTile(
                    leading: const Icon(
                      Icons.music_note,
                      color: brightGreen,
                    ),
                    title: Text(
                      (song['title'] ?? 'Unknown Song').toString(),
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: Text(
                      (song['artist'] ?? '').toString(),
                      style: const TextStyle(color: Colors.white60),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    } catch (e) {
      if (mounted) showMessage('Music Queue লোড হয়নি: $e');
    }
  }

  // ---------------- COMMON DIALOG FIELD ----------------

  Widget _dialogField(
    TextEditingController controller,
    String label, {
    bool number = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType:
          number ? TextInputType.number : TextInputType.text,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        enabledBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: Colors.white24),
        ),
        focusedBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: brightGreen),
        ),
      ),
    );
  }

  // ---------------- GIFT ----------------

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
                      backgroundImage:
                          photo.isNotEmpty ? NetworkImage(photo) : null,
                      child: photo.isEmpty
                          ? const Icon(Icons.person, color: Colors.white)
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
                  onTap: () => Navigator.pop(sheetContext, profile),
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

  // ---------------- MORE MENU ----------------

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
                            case 'Room Mode':
                              _openRoomMode();
                              break;
                            case 'Red Pack':
                              _openRedPack();
                              break;
                            case 'PK':
                              _openPk();
                              break;
                            case 'Clear Chat':
                              _clearChat();
                              break;
                            case 'Music':
                              _openMusicMenu();
                              break;
                            case 'Room Theme':
                              _openRoomTheme();
                              break;
                            case 'Unlock':
                              _toggleRoomLock();
                              break;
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
                            default:
                              _showComingSoon(name);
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

  Future<void> _openMusicMenu() async {
    final action = await _selectOption(
      'Music',
      ['Add Music', 'View Music Queue'],
    );

    if (action == 'Add Music') {
      await _openMusic();
    } else if (action == 'View Music Queue') {
      await _showMusicQueue();
    }
  }

  void _clearChat() {
    setState(() => _messages.clear());
    showMessage('এই ডিভাইসের চ্যাট তালিকা পরিষ্কার হয়েছে।');
  }

  void _showComingSoon(String name) {
    showMessage('$name অপশনটি মেনুতে রাখা হয়েছে। পরবর্তী ধাপে চালু হবে।');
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
                      backgroundImage:
                          photo.isNotEmpty ? NetworkImage(photo) : null,
                      child: photo.isEmpty
                          ? const Icon(Icons.person, color: Colors.white)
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
            'Room: $_displayRoomName\n'
            'Room ID: $_roomID\n'
            'Microphone Seats: ${micSeats.length}\n'
            'Status: ${_roomConnected ? 'Connected' : 'Disconnected'}\n'
            'Room Lock: ${_roomLocked ? 'Locked' : 'Unlocked'}',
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
    _chatSubscription?.cancel();
    _settingsSubscription?.cancel();
    _redPacketSubscription?.cancel();
    _treasureSubscription?.cancel();
    _gameSubscription?.cancel();
    _pkSubscription?.cancel();
    _musicSubscription?.cancel();

    _chatController.dispose();
    _chatScrollController.dispose();

    unawaited(RoomDataService.instance.leaveSeat(_roomID));
    unawaited(ZegoService.instance.leaveRoom());

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const seatColumns = 6;
    const seatHeight = 82.0;
    final rows = (micSeats.length / seatColumns).ceil();
    final seatGridHeight = rows * seatHeight;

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
                padding: const EdgeInsets.fromLTRB(12, 5, 12, 2),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _displayRoomName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 4, 7, 5),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _openMyProfile,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.13),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: brightGreen.withOpacity(0.25),
                            ),
                          ),
                          child: Row(
                            children: [
                              _withVipFrame(
                                frameId: _displaySelectedFrame,
                                size: 42,
                                child: CircleAvatar(
                                  radius: 21,
                                  backgroundColor: brightGreen,
                                  backgroundImage: _displayPhotoUrl.isNotEmpty
                                      ? NetworkImage(_displayPhotoUrl)
                                      : null,
                                  child: _displayPhotoUrl.isEmpty
                                      ? const Icon(Icons.person, color: Colors.white)
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _displayUserName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    _buildIdWithFrame(
                                      _displayUserId,
                                      _displaySelectedFrame,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.badge_outlined, color: Colors.white),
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
                        size: 27,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    const Icon(Icons.emoji_events, color: Colors.amber, size: 21),
                    const SizedBox(width: 7),
                    const Text(
                      '0',
                      style: TextStyle(color: Colors.amber, fontSize: 16),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white12,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.people_alt, color: brightGreen, size: 16),
                          const SizedBox(width: 5),
                          Text(
                            '${_seatProfiles.length}',
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: brightGreen.withOpacity(0.13),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        _displayRoomName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: brightGreen,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_roomAnnouncement.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 2, 12, 5),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: brightGreen.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: brightGreen.withOpacity(0.35)),
                    ),
                    child: Text(
                      _roomAnnouncement,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: SizedBox(
                  height: seatGridHeight,
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    itemCount: micSeats.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: seatColumns,
                      mainAxisExtent: seatHeight,
                      crossAxisSpacing: 2,
                      mainAxisSpacing: 0,
                    ),
                    itemBuilder: (context, index) {
                      final seatNumber = index + 1;
                      final profile = _seatProfiles[seatNumber];
                      final occupantId = profile?['user_id']?.toString();
                      final name = (profile?['display_name'] ?? '').toString();
                      final photoUrl = (profile?['photo_url'] ?? '').toString();
                      final frameId = (profile?['selected_frame'] ?? '').toString();

                      return GestureDetector(
                        onTap: () => _toggleMicrophone(index),
                        child: ValueListenableBuilder<Set<String>>(
                          valueListenable: ZegoService.instance.speakingUserIds,
                          builder: (context, speakingIds, child) {
                            final isSpeaking = occupantId != null &&
                                speakingIds.contains(occupantId);
                            return Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 47,
                                      height: 47,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSpeaking
                                            ? brightGreen.withOpacity(0.35)
                                            : profile != null
                                                ? Colors.white24
                                                : Colors.white10,
                                        border: Border.all(
                                          color: isSpeaking
                                              ? brightGreen
                                              : profile != null
                                                  ? Colors.white70
                                                  : Colors.white30,
                                          width: isSpeaking ? 2.5 : 1.2,
                                        ),
                                        boxShadow: isSpeaking
                                            ? [
                                                BoxShadow(
                                                  color: brightGreen.withOpacity(0.55),
                                                  blurRadius: 12,
                                                  spreadRadius: 2,
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: ClipOval(
                                        child: profile != null && photoUrl.isNotEmpty
                                            ? Image.network(
                                                photoUrl,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) =>
                                                    const Icon(Icons.person, color: Colors.white),
                                              )
                                            : Icon(
                                                profile == null
                                                    ? Icons.add
                                                    : Icons.person,
                                                color: Colors.white,
                                                size: 22,
                                              ),
                                      ),
                                    ),
                                    if (frameId.isNotEmpty)
                                      Positioned(
                                        left: -4,
                                        top: -4,
                                        right: -4,
                                        bottom: -4,
                                        child: IgnorePointer(
                                          child: _withVipFrame(
                                            frameId: frameId,
                                            size: 55,
                                            child: const SizedBox.expand(),
                                          ),
                                        ),
                                      ),
                                    Positioned(
                                      right: -3,
                                      bottom: -2,
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF003D29),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          micSeats[index] ? Icons.mic : Icons.mic_off,
                                          color: micSeats[index] ? brightGreen : Colors.white70,
                                          size: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  profile == null
                                      ? 'Seat $seatNumber'
                                      : (name.isEmpty ? 'User' : name),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: profile == null ? Colors.white54 : Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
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
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 4),
                child: Row(
                  children: [
                    tabButton('All', 0),
                    const SizedBox(width: 22),
                    tabButton('Message', 1),
                    const SizedBox(width: 22),
                    tabButton('Gift', 2),
                    const Spacer(),
                    if (_connecting)
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.5,
                          color: brightGreen,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      controller: _chatScrollController,
                      padding: const EdgeInsets.fromLTRB(12, 7, 58, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (selectedTab == 0 || selectedTab == 1) ...[
                            _buildWelcomeMessage(),
                            const SizedBox(height: 10),
                            _buildHostMessage(),
                            const SizedBox(height: 8),
                            ..._messages.map(_buildChatMessage),
                          ],
                          if (selectedTab == 1 && _messages.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text(
                                'এখনো কোনো মেসেজ নেই।',
                                style: TextStyle(color: Colors.white60),
                              ),
                            ),
                          if (selectedTab == 2) ...[
                            ..._messages.map(_buildChatMessage),
                            if (_messages.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'এখনো কোনো গিফট বা মেসেজ নেই।',
                                  style: TextStyle(color: Colors.white60),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                    Positioned(
                      right: 2,
                      top: 38,
                      child: Column(
                        children: [
                          IconButton(
                            onPressed: _openGiftDialog,
                            icon: const Text('🎁', style: TextStyle(fontSize: 29)),
                          ),
                          const SizedBox(height: 5),
                          IconButton(
                            onPressed: _openTreasure,
                            icon: const Text('💎', style: TextStyle(fontSize: 27)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(3, 7, 3, 7),
                decoration: BoxDecoration(
                  color: const Color(0xFF002A1B),
                  border: Border(
                    top: BorderSide(color: brightGreen.withOpacity(0.25)),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(child: bottomButton(Icons.waving_hand, 'Hi', _sendHi)),
                    Expanded(child: bottomButton(Icons.chat_bubble_outline, 'Chat', _openChat)),
                    Expanded(child: bottomButton(Icons.sports_esports, 'Game', _openGames)),
                    Expanded(child: bottomButton(Icons.card_giftcard, 'Gift', _openGiftDialog, highlight: true)),
                    Expanded(
                      child: bottomButton(
                        ZegoService.instance.isPublishing ? Icons.mic : Icons.mic_off,
                        'Mic',
                        _toggleSound,
                      ),
                    ),
                    Expanded(
                      child: bottomButton(
                        Icons.volume_up,
                        'Speaker',
                        () => _openMoreOptions(),
                      ),
                    ),
                    Expanded(
                      child: bottomButton(
                        Icons.emoji_emotions_outlined,
                        'Emoji',
                        () => _openChat(initialText: '😊'),
                      ),
                    ),
                    Expanded(child: bottomButton(Icons.apps, 'More', _openMoreOptions)),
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
          child: Icon(Icons.volume_up, color: Colors.white),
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
          child: Icon(Icons.person, color: Colors.white),
        ),
        SizedBox(width: 9),
        Text(
          'Fresh Live Host',
          style: TextStyle(color: Colors.white, fontSize: 15),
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
      onTap: () => setState(() => selectedTab = index),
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 1),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                color: highlight
                    ? brightGreen.withOpacity(0.25)
                    : Colors.white.withOpacity(0.10),
                shape: BoxShape.circle,
                border: Border.all(
                  color: highlight ? brightGreen.withOpacity(0.7) : Colors.white24,
                ),
              ),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 8,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
