import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StaffManagementScreen extends StatefulWidget {
  const StaffManagementScreen({super.key});

  @override
  State<StaffManagementScreen> createState() => _StaffManagementScreenState();
}

class _StaffManagementScreenState extends State<StaffManagementScreen> {
  final SupabaseClient _db = Supabase.instance.client;
  final TextEditingController _idController = TextEditingController();

  static const Color _bg = Color(0xFFF3EDFF);
  static const Color _purple = Color(0xFF7041A6);
  static const Map<String, String> _roles = {
    'all_country_manager': 'All Country Manager',
    'super_admin': 'Super Admin',
    'manager': 'Manager',
    'admin': 'Admin',
    'bd': 'BD',
    'agency': 'Agency',
    'hosting': 'Hosting',
  };

  bool _loading = true;
  bool _working = false;
  bool _isOwner = false;
  bool _isCountryManager = false;
  String _selectedRole = 'manager';
  Map<String, dynamic>? _foundUser;
  List<Map<String, dynamic>> _staff = [];

  bool get _canManage => _isOwner || _isCountryManager;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  void _msg(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> _initialize() async {
    try {
      final owner = await _db.rpc('fresh_live_is_owner');
      final countryManager =
          await _db.rpc('fresh_live_is_country_manager');
      _isOwner = owner == true;
      _isCountryManager = countryManager == true;
      if (_canManage) await _loadStaff();
    } catch (e) {
      _msg('Management permission লোড হয়নি: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadStaff() async {
    try {
      final rows = await _db
          .from('fresh_live_staff_roles')
          .select('user_id,role,created_at,updated_at')
          .order('created_at', ascending: false);

      final result = <Map<String, dynamic>>[];
      for (final row in rows) {
        final uid = row['user_id'].toString();
        Map<String, dynamic> profile = {};
        String publicId = '—';
        try {
          final p = await _db
              .from('profiles')
              .select('display_name,photo_url')
              .eq('user_id', uid)
              .maybeSingle();
          if (p != null) profile = Map<String, dynamic>.from(p);
        } catch (_) {}
        try {
          final idRow = await _db
              .from('user_public_ids')
              .select('public_id')
              .eq('user_id', uid)
              .maybeSingle();
          publicId = idRow?['public_id']?.toString() ?? '—';
        } catch (_) {}
        result.add({
          ...Map<String, dynamic>.from(row),
          'display_name': profile['display_name'] ?? 'Fresh Live User',
          'photo_url': profile['photo_url'] ?? '',
          'public_id': publicId,
        });
      }
      if (mounted) setState(() => _staff = result);
    } catch (e) {
      _msg('Staff তালিকা লোড হয়নি: $e');
    }
  }

  Future<void> _findUser() async {
    final publicId = _idController.text.trim();
    if (publicId.isEmpty) {
      _msg('Public ID লিখুন।');
      return;
    }
    setState(() {
      _working = true;
      _foundUser = null;
    });
    try {
      final result = await _db.rpc(
        'fresh_live_find_user_by_public_id',
        params: {'p_public_id': publicId},
      );
      Map<String, dynamic>? data;
      if (result is Map) {
        data = Map<String, dynamic>.from(result);
      } else if (result is List && result.isNotEmpty && result.first is Map) {
        data = Map<String, dynamic>.from(result.first);
      }
      if (data == null || data['user_id'] == null) {
        _msg('এই Public ID পাওয়া যায়নি।');
      } else if (data['user_id'].toString() == _db.auth.currentUser?.id) {
        _msg('নিজের আইডিতে staff role দেওয়া যাবে না।');
      } else {
        setState(() {
          _foundUser = data;
          final existing = (data?['current_role'] ?? '').toString();
          if (_roles.containsKey(existing) &&
              (existing != 'all_country_manager' || _isOwner)) {
            _selectedRole = existing;
          } else {
            _selectedRole = 'manager';
          }
        });
      }
    } catch (e) {
      _msg('ইউজার খুঁজে পাওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _assignRole() async {
    final target = _foundUser;
    if (target == null || _working) return;
    if (!_isOwner && _selectedRole == 'all_country_manager') {
      _msg('শুধু Owner Country Manager নিয়োগ করতে পারবেন।');
      return;
    }
    setState(() => _working = true);
    try {
      await _db.rpc(
        'fresh_live_assign_staff_role',
        params: {
          'p_user_id': target['user_id'].toString(),
          'p_role': _selectedRole,
        },
      );
      _msg('${_roles[_selectedRole]} Access দেওয়া হয়েছে।');
      setState(() => _foundUser = null);
      _idController.clear();
      await _loadStaff();
    } catch (e) {
      _msg('Role দেওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _revokeRole(Map<String, dynamic> person) async {
    final uid = person['user_id'].toString();
    final role = person['role'].toString();
    if (role == 'all_country_manager' && !_isOwner) {
      _msg('শুধু Owner Country Manager-এর Access বাতিল করতে পারবেন।');
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Access বাতিল'),
        content: Text(
          '${person['display_name']} - ${_roles[role] ?? role} Access বাতিল করবেন?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('না'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('বাতিল করুন'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    setState(() => _working = true);
    try {
      await _db.rpc(
        'fresh_live_revoke_staff_role',
        params: {'p_user_id': uid},
      );
      _msg('Access বাতিল হয়েছে।');
      await _loadStaff();
    } catch (e) {
      _msg('Access বাতিল হয়নি: $e');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'all_country_manager':
        return const Color(0xFFB8860B);
      case 'super_admin':
        return const Color(0xFFC62828);
      case 'manager':
        return const Color(0xFF1976D2);
      case 'admin':
        return const Color(0xFF7B1FA2);
      case 'bd':
        return const Color(0xFF16865B);
      case 'agency':
        return const Color(0xFFE07822);
      case 'hosting':
        return const Color(0xFFD63384);
      default:
        return _purple;
    }
  }

  Widget _roleBadge(String role) {
    final color = _roleColor(role);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(.12),
        border: Border.all(color: color.withOpacity(.55)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _roles[role] ?? role,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('Management Panel'),
        backgroundColor: _purple,
        foregroundColor: Colors.white,
        toolbarHeight: 48,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : !_canManage
              ? const Center(
                  child: Text('আপনার Management Access নেই।'),
                )
              : ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isOwner ? 'Owner Control' : 'Country Manager Control',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: _purple,
                              ),
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'ইউজারের Public ID দিয়ে খুঁজে তার Management Role নির্ধারণ করুন।',
                              style: TextStyle(fontSize: 11),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _idController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'User Public ID',
                                isDense: true,
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  onPressed: _working ? null : _findUser,
                                  icon: const Icon(Icons.search),
                                ),
                              ),
                              onSubmitted: (_) => _findUser(),
                            ),
                            if (_foundUser != null) ...[
                              const SizedBox(height: 10),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CircleAvatar(
                                  backgroundImage:
                                      (_foundUser!['photo_url'] ?? '').toString().isNotEmpty
                                          ? NetworkImage(
                                              _foundUser!['photo_url'].toString(),
                                            )
                                          : null,
                                  child: (_foundUser!['photo_url'] ?? '').toString().isEmpty
                                      ? const Icon(Icons.person)
                                      : null,
                                ),
                                title: Text(
                                  (_foundUser!['display_name'] ?? 'Fresh Live User').toString(),
                                ),
                                subtitle: Text('ID: ${_foundUser!['public_id']}'),
                              ),
                              if ((_foundUser!['current_role'] ?? '').toString().isNotEmpty)
                                _roleBadge(_foundUser!['current_role'].toString()),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String>(
                                value: _selectedRole,
                                isDense: true,
                                decoration: const InputDecoration(
                                  labelText: 'Select Management Role',
                                  border: OutlineInputBorder(),
                                ),
                                items: _roles.entries
                                    .where((entry) =>
                                        _isOwner ||
                                        entry.key != 'all_country_manager')
                                    .map(
                                      (entry) => DropdownMenuItem(
                                        value: entry.key,
                                        child: Text(entry.value),
                                      ),
                                    )
                                    .toList(),
                                onChanged: _working
                                    ? null
                                    : (value) {
                                        if (value != null) {
                                          setState(() => _selectedRole = value);
                                        }
                                      },
                              ),
                              const SizedBox(height: 9),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: _working ? null : _assignRole,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: _purple,
                                  ),
                                  child: Text(
                                    _working ? 'অপেক্ষা করুন...' : 'Give Access',
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Current Staff',
                            style: TextStyle(
                              color: _purple,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _working ? null : _loadStaff,
                          icon: const Icon(Icons.refresh, color: _purple),
                        ),
                      ],
                    ),
                    if (_staff.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('এখনো কোনো Staff Role দেওয়া হয়নি।'),
                        ),
                      )
                    else
                      ..._staff.map((person) {
                        final role = person['role'].toString();
                        final photo = (person['photo_url'] ?? '').toString();
                        return Card(
                          margin: const EdgeInsets.only(bottom: 6),
                          child: ListTile(
                            dense: true,
                            leading: CircleAvatar(
                              radius: 19,
                              backgroundImage:
                                  photo.isNotEmpty ? NetworkImage(photo) : null,
                              child: photo.isEmpty
                                  ? const Icon(Icons.person, size: 18)
                                  : null,
                            ),
                            title: Text(
                              person['display_name'].toString(),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Public ID: ${person['public_id']}',
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                  const SizedBox(height: 4),
                                  _roleBadge(role),
                                ],
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: 'Revoke Access',
                              onPressed: _working
                                  ? null
                                  : () => _revokeRole(person),
                              icon: const Icon(
                                Icons.remove_circle_outline,
                                color: Colors.red,
                                size: 20,
                              ),
                            ),
                          ),
                        );
                      }),
                  ],
                ),
    );
  }
}
