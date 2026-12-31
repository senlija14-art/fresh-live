
import 'package:flutter/material.dart';
import 'room_member_tile.dart';

class RoomMemberList extends StatelessWidget {
  final List<RoomMemberListItem> members;
  final ValueChanged<RoomMemberListItem>? onMemberTap;

  const RoomMemberList({
    super.key,
    required this.members,
    this.onMemberTap,
  });

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'No members in this room',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: members.length,
      separatorBuilder: (_, __) => const Divider(
        color: Colors.white12,
        height: 1,
      ),
      itemBuilder: (context, index) {
        final member = members[index];

        return RoomMemberTile(
          userName: member.userName,
          photoUrl: member.photoUrl,
          role: member.role,
          isMuted: member.isMuted,
          isOnline: member.isOnline,
          onTap: () => onMemberTap?.call(member),
        );
      },
    );
  }
}

class RoomMemberListItem {
  final String userId;
  final String userName;
  final String? photoUrl;
  final String role;
  final bool isMuted;
  final bool isOnline;

  const RoomMemberListItem({
    required this.userId,
    required this.userName,
    this.photoUrl,
    this.role = 'Member',
    this.isMuted = false,
    this.isOnline = true,
  });
}
