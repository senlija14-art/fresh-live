import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StaffManagementScreen extends StatefulWidget {
  const StaffManagementScreen({super.key});

  @override
  State<StaffManagementScreen> createState() =>
      _StaffManagementScreenState();
}

class _StaffManagementScreenState
    extends State<StaffManagementScreen> {
  static const Color purple = Color(0xFF7900D8);
  static const Color darkPurple = Color(0xFF36005F);
  static const Color gold = Color(0xFFFFD45C);
  static const Color background = Color(0xFFF7F0FF);

  final SupabaseClient db = Supabase.instance.client;
  final TextEditingController idController =
      TextEditingController();

  bool loading = true;
  bool searching = false;
  bool assigning = false;

  bool isOwner = false;
  String myRole = '';

  Map<String, dynamic>? selectedUser;
  String selectedRole = 'manager';

  List<Map<String, dynamic>> staffList = [];

  // Database role key and displayed role name.
  static const List<Map<String, String>> roles = [
    {
      'key': 'all_country_manager',
      'name': 'Country Manager',
    },
    {
      'key': 'manager',
      'name': 'Manager',
    },
    {
      'key': 'admin',
      'name': 'Admin',
    },
    {
      'key': 'super_admin',
      'name': 'Super Admin',
    },
    {
      'key': 'bd',
      'name': 'BD',
    },
    {
      'key': 'agency',
      'name': 'Agency',
    },
    {
      'key': 'hosting',
      'name': 'Hosting',
    },
  ];

  static const List<String> hierarchy = [
    'owner',
    'all_country_manager',
    'manager',
    'admin',
    'super_admin',
    'bd',
    'agency',
    'hosting',
  ];

  int _rank(String role) {
    final index = hierarchy.indexOf(role);
    return index < 0 ? 999 : index;
  }

  String _roleName(String role) {
    if (role == 'owner') return 'Apps Owner';

    for (final item in roles) {
      if (item['key'] == role) {
        return item['name']!;
      }
    }

    return role;
  }

  List<Map<String, String>> get allowedRoles {
    if (isOwner) return roles;

    final myRank = _rank(myRole);

    return roles.where((role) {
      return _rank(role['key']!) > myRank;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    idController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    try {
      final user = db.auth.currentUser;

      if (user == null) {
        throw Exception('প্রথমে লগইন করুন।');
      }

      final ownerResult =
          await db.rpc('fresh_live_is_owner');

      isOwner = ownerResult == true;

      if (isOwner) {
        myRole = 'owner';
      } else {
        final managerResult =
            await db.rpc('fresh_live_is_country_manager');

        if (managerResult == true) {
          myRole = 'all_country_manager';
        } else {
          final result = await db
              .from('fresh_live_staff_roles')
              .select('role')
              .eq('user_id', user.id)
              .limit(1);

          if (result.isNotEmpty) {
            myRole = result.first['role'].toString();
          }
        }
      }

      if (!isOwner && myRole.isEmpty) {
        throw Exception(
          'আপনার Management Panel ব্যবহারের অনুমতি নেই।',
        );
      }

      if (allowedRoles.isNotEmpty) {
        selectedRole = allowedRoles.first['key']!;
      }

      await _loadStaff();
    } catch (e) {
      _showMessage(e.toString());
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> _loadStaff() async {
    try {
      final rows = await db
          .from('fresh_live_staff_roles')
          .select('user_id, role, created_at')
          .order('created_at', ascending: false);

      final List<Map<String, dynamic>> loaded = [];

      for (final row in rows) {
        final userId = row['user_id'].toString();

        final profile = await db
            .from('profiles')
            .select('display_name, photo_url')
            .eq('user_id', userId)
            .maybeSingle();

        final publicId = await db
            .from('user_public_ids')
            .select('public_id')
            .eq('user_id', userId)
            .maybeSingle();

        loaded.add({
          'user_id': userId,
          'role': row['role'].toString(),
          'created_at': row['created_at'],
          'display_name':
              profile?['display_name'] ?? 'Fresh Live User',
          'photo_url': profile?['photo_url'] ?? '',
          'public_id': publicId?['public_id']?.toString() ?? '—',
        });
      }

      if (mounted) {
        setState(() => staffList = loaded);
      }
    } catch (e) {
      _showMessage('Staff List লোড করা যায়নি: $e');
    }
  }

  Future<void> _searchUser() async {
    final publicId = idController.text.trim();

    if (publicId.isEmpty) {
      _showMessage('Public ID লিখুন।');
      return;
    }

    setState(() {
      searching = true;
      selectedUser = null;
    });

    try {
      final result = await db.rpc(
        'fresh_live_find_user_by_public_id',
        params: {
          'p_public_id': publicId,
        },
      );

      dynamic userData = result;

      if (userData is List) {
        if (userData.isEmpty) {
          throw Exception('এই Public ID পাওয়া যায়নি।');
        }
        userData = userData.first;
      }

      if (userData is! Map) {
        throw Exception('ইউজারের তথ্য পাওয়া যায়নি।');
      }

      final user = Map<String, dynamic>.from(userData);

      final userId = (user['user_id'] ??
              user['id'] ??
              '')
          .toString();

      if (userId.isEmpty) {
        throw Exception('User ID পাওয়া যায়নি।');
      }

      if (userId == db.auth.currentUser?.id) {
        throw Exception('নিজেকে Staff করা যাবে না।');
      }

      if (mounted) {
        setState(() {
          selectedUser = {
            ...user,
            'user_id': userId,
            'display_name':
                user['display_name'] ??
                user['name'] ??
                'Fresh Live User',
            'photo_url': user['photo_url'] ?? '',
            'public_id': user['public_id'] ?? publicId,
          };
        });
      }
    } catch (e) {
      _showMessage(e.toString());
    } finally {
      if (mounted) {
        setState(() => searching = false);
      }
    }
  }

  Future<void> _giveAccess() async {
    final user = selectedUser;

    if (user == null) {
      _showMessage('প্রথমে ইউজার সার্চ করুন।');
      return;
    }

    if (!allowedRoles.any(
      (role) => role['key'] == selectedRole,
    )) {
      _showMessage('এই Role দেওয়ার অনুমতি আপনার নেই।');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Give Management Access'),
        content: Text(
          '${user['display_name']} কে '
          '${_roleName(selectedRole)} Role দিতে চান?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => assigning = true);

    try {
      await db.rpc(
        'fresh_live_assign_staff_role',
        params: {
          'p_user_id': user['user_id'].toString(),
          'p_role': selectedRole,
        },
      );

      if (!mounted) return;

      _showMessage('Management Role সফলভাবে দেওয়া হয়েছে।');

      setState(() {
        selectedUser = null;
        idController.clear();
      });

      await _loadStaff();
    } catch (e) {
      _showMessage('Role দেওয়া যায়নি: $e');
    } finally {
      if (mounted) {
        setState(() => assigning = false);
      }
    }
  }

  Future<void> _revokeAccess(
    Map<String, dynamic> staff,
  ) async {
    final targetRole = staff['role'].toString();

    if (!isOwner &&
        _rank(targetRole) <= _rank(myRole)) {
      _showMessage(
        'আপনার সমান বা উচ্চতর Role বাতিল করার অনুমতি নেই।',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Revoke Access'),
        content: Text(
          '${staff['display_name']} এর '
          '${_roleName(targetRole)} Role বাতিল করবেন?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () =>
                Navigator.pop(context, true),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await db.rpc(
        'fresh_live_revoke_staff_role',
        params: {
          'p_user_id': staff['user_id'].toString(),
        },
      );

      _showMessage('Role বাতিল করা হয়েছে।');
      await _loadStaff();
    } catch (e) {
      _showMessage('Role বাতিল করা যায়নি: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'all_country_manager':
        return const Color(0xFFFFB300);
      case 'manager':
        return Colors.blue;
      case 'admin':
        return Colors.deepPurple;
      case 'super_admin':
        return Colors.red;
      case 'bd':
        return Colors.green;
      case 'agency':
        return Colors.orange;
      case 'hosting':
        return Colors.teal;
      default:
        return purple;
    }
  }

  Widget _roleBadge(String role) {
    final color = _roleColor(role);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _roleName(role),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: purple),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(
            color: darkPurple,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _staffCard(Map<String, dynamic> staff) {
    final role = staff['role'].toString();
    final photo = staff['photo_url'].toString();

    final canRevoke = isOwner ||
        _rank(role) > _rank(myRole);

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: purple.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: Colors.deepPurple.shade100,
            backgroundImage: photo.isNotEmpty
                ? NetworkImage(photo)
                : null,
            child: photo.isEmpty
                ? const Icon(
                    Icons.person,
                    color: purple,
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  staff['display_name'].toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkPurple,
                  ),
                ),
                Text(
                  'ID: ${staff['public_id']}',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                _roleBadge(role),
              ],
            ),
          ),
          if (canRevoke)
            IconButton(
              tooltip: 'Revoke',
              onPressed: () => _revokeAccess(staff),
              icon: const Icon(
                Icons.remove_circle,
                color: Colors.red,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: darkPurple,
        foregroundColor: Colors.white,
        title: const Text(
          'Management Panel',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _loadStaff,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: gold, width: 2),
                    ),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.admin_panel_settings,
                              color: purple,
                              size: 35,
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Owner Control',
                                style: TextStyle(
                                  color: darkPurple,
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Text(
                          'আপনার Role: ${_roleName(myRole)}',
                          style: const TextStyle(
                            color: purple,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 15),
                        TextField(
                          controller: idController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            hintText: 'User Public ID লিখুন',
                            prefixIcon: const Icon(
                              Icons.search,
                              color: purple,
                            ),
                            border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(13),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed:
                                searching ? null : _searchUser,
                            icon: searching
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child:
                                        CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.search),
                            label: const Text('Search User'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: purple,
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.all(13),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selectedUser != null) ...[
                    const SizedBox(height: 15),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE9FFEF),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.green,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedUser!['display_name']
                                .toString(),
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: darkPurple,
                            ),
                          ),
                          Text(
                            'Public ID: '
                            '${selectedUser!['public_id']}',
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Select Management Role',
                            style: TextStyle(
                              color: purple,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 7),
                          DropdownButtonFormField<String>(
                            value: allowedRoles.any(
                              (r) => r['key'] == selectedRole,
                            )
                                ? selectedRole
                                : allowedRoles.first['key'],
                            decoration: const InputDecoration(
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(),
                            ),
                            items: allowedRoles.map((role) {
                              return DropdownMenuItem<String>(
                                value: role['key'],
                                child: Text(role['name']!),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(
                                  () => selectedRole = value,
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed:
                                  assigning ? null : _giveAccess,
                              icon: const Icon(Icons.verified_user),
                              label: Text(
                                assigning
                                    ? 'Please wait...'
                                    : 'Give Access',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: purple,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.all(14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  _sectionTitle(
                    'Current Staff',
                    Icons.groups,
                  ),
                  const SizedBox(height: 12),
                  if (staffList.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'এখনো কোনো Staff নিয়োগ করা হয়নি।',
                          style: TextStyle(color: Colors.black54),
                        ),
                      ),
                    )
                  else
                    ...staffList.map(_staffCard),
                  const SizedBox(height: 15),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEDCFF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Apps Owner সর্বোচ্চ ক্ষমতার অধিকারী। '
                      'এরপর Country Manager, Manager, Admin, '
                      'Super Admin, BD, Agency এবং Hosting।',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: darkPurple,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
