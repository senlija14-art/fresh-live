import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OwnerUserManagementScreen extends StatefulWidget {
  const OwnerUserManagementScreen({super.key});

  @override
  State<OwnerUserManagementScreen> createState() =>
      _OwnerUserManagementScreenState();
}

class _OwnerUserManagementScreenState extends State<OwnerUserManagementScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final TextEditingController _publicIdController = TextEditingController();

  Map<String, dynamic>? _user;
  bool _loading = false;
  bool _saving = false;
  String? _error;

  static const Color _background = Color(0xFF100D20);
  static const Color _card = Color(0xFF211B35);
  static const Color _purple = Color(0xFF9B7BFF);
  static const Color _green = Color(0xFF35D39A);
  static const Color _red = Color(0xFFFF647C);
  static const Color _muted = Color(0xFFAAA4BC);

  @override
  void dispose() {
    _publicIdController.dispose();
    super.dispose();
  }

  String _text(dynamic value, [String fallback = '—']) {
    if (value == null || value.toString().trim().isEmpty) return fallback;
    return value.toString();
  }

  bool get _isBanned => _user?['is_banned'] == true;
  bool get _isSuspended => _user?['is_suspended'] == true;

  Future<void> _searchUser() async {
    final publicId = _publicIdController.text.trim();
    if (publicId.isEmpty) {
      _showMessage('প্রথমে Public ID লিখুন।');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _user = null;
    });

    try {
      final result = await _supabase.rpc(
        'fresh_live_owner_user_lookup',
        params: {'p_public_id': publicId},
      );

      if (result == null) {
        throw Exception('এই Public ID-এর কোনো ইউজার পাওয়া যায়নি।');
      }

      if (!mounted) return;
      setState(() {
        _user = Map<String, dynamic>.from(result as Map);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _cleanError(e);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changeStatus({
    required String action,
    required bool enabled,
  }) async {
    if (_user == null || _saving) return;

    final reasonController = TextEditingController(
      text: _text(_user?['reason'], ''),
    );

    final actionName = action == 'ban' ? 'Ban' : 'Suspend';
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _card,
        title: Text(
          enabled ? '$actionName User' : 'Remove $actionName',
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              enabled
                  ? 'এই ইউজারের জন্য কারণ লিখুন।'
                  : 'কারণটি পরিবর্তন করতে চাইলে লিখুন, না হলে খালি রাখুন।',
              style: const TextStyle(color: _muted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'কারণ / নোট',
                hintStyle: const TextStyle(color: _muted),
                filled: true,
                fillColor: _background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, reasonController.text.trim()),
            child: const Text('নিশ্চিত করুন'),
          ),
        ],
      ),
    );
    reasonController.dispose();

    if (result == null) return;

    setState(() => _saving = true);
    try {
      final response = await _supabase.rpc(
        'fresh_live_owner_set_user_status',
        params: {
          'p_public_id': _text(_user?['public_id'], _publicIdController.text),
          'p_action': action,
          'p_enabled': enabled,
          'p_reason': result,
        },
      );

      if (response != null) {
        _user = Map<String, dynamic>.from(response as Map);
      } else {
        await _searchUser();
      }

      if (!mounted) return;
      setState(() {});
      _showMessage(
        enabled
            ? (action == 'ban'
                ? 'ইউজারকে Ban করা হয়েছে।'
                : 'ইউজারকে Suspend করা হয়েছে।')
            : (action == 'ban'
                ? 'Ban তুলে নেওয়া হয়েছে।'
                : 'Suspend তুলে নেওয়া হয়েছে।'),
      );
    } catch (e) {
      if (mounted) _showMessage(_cleanError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _cleanError(Object error) {
    final value = error.toString();
    return value.replaceFirst('Exception: ', '').replaceFirst('PostgrestException(message: ', '');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _card,
      ),
    );
  }

  Widget _statusChip(String label, bool active, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: active ? color.withOpacity(0.16) : Colors.white10,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? color.withOpacity(0.65) : Colors.white24,
        ),
      ),
      child: Text(
        active ? label : '$label: No',
        style: TextStyle(
          color: active ? color : _muted,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(label, style: const TextStyle(color: _muted)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: Colors.white,
        title: const Text('User Management'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF34245E), Color(0xFF211B35)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Find and manage a user',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Public ID দিয়ে ইউজার খুঁজে তার অ্যাকাউন্টের moderation status নিয়ন্ত্রণ করুন।',
                    style: TextStyle(color: Colors.white70, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _publicIdController,
                    style: const TextStyle(color: Colors.white),
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _searchUser(),
                    decoration: InputDecoration(
                      labelText: 'User Public ID',
                      labelStyle: const TextStyle(color: _muted),
                      hintText: 'Public ID লিখুন',
                      hintStyle: const TextStyle(color: _muted),
                      prefixIcon: const Icon(Icons.person_search, color: _purple),
                      filled: true,
                      fillColor: _background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _loading ? null : _searchUser,
                      icon: _loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.search),
                      label: Text(_loading ? 'Searching...' : 'Search User'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _purple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: _red.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_error!, style: const TextStyle(color: _red)),
              ),
            ],
            if (_user != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 27,
                          backgroundColor: _purple.withOpacity(0.2),
                          backgroundImage: _text(_user?['photo_url'], '') == ''
                              ? null
                              : NetworkImage(_text(_user?['photo_url'], '')),
                          child: _text(_user?['photo_url'], '') == ''
                              ? const Icon(Icons.person, color: Colors.white)
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _text(_user?['display_name'], 'Fresh Live User'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'ID: ${_text(_user?['public_id'])}',
                                style: const TextStyle(color: _muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _statusChip('Suspended', _isSuspended, Colors.orangeAccent),
                        _statusChip('Banned', _isBanned, _red),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(color: Colors.white12),
                    _infoRow('User ID', _text(_user?['user_id'])),
                    _infoRow('Coin Balance', _text(_user?['coin_balance'], '0')),
                    _infoRow(
                      'Reason',
                      _text(_user?['reason'], 'কোনো কারণ দেওয়া হয়নি'),
                    ),
                    _infoRow(
                      'Updated',
                      _text(_user?['updated_at'], 'এখনো পরিবর্তন হয়নি'),
                    ),
                    const SizedBox(height: 14),
                    if (_saving)
                      const Center(child: CircularProgressIndicator())
                    else ...[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => _changeStatus(
                            action: 'suspend',
                            enabled: !_isSuspended,
                          ),
                          icon: Icon(
                            _isSuspended ? Icons.lock_open : Icons.pause_circle,
                          ),
                          label: Text(
                            _isSuspended ? 'Remove Suspension' : 'Suspend User',
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.orange.shade800,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                        ),
                      ),
                      const SizedBox(height: 9),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => _changeStatus(
                            action: 'ban',
                            enabled: !_isBanned,
                          ),
                          icon: Icon(
                            _isBanned ? Icons.check_circle_outline : Icons.block,
                          ),
                          label: Text(_isBanned ? 'Unban User' : 'Ban User'),
                          style: FilledButton.styleFrom(
                            backgroundColor: _isBanned ? _green : _red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'নোট: এখানে Ban/Suspend status সংরক্ষণ ও পরিবর্তন করা যায়। পুরো অ্যাপে লগইন, রুমে প্রবেশ ও অন্যান্য কার্যক্রমে এই status কার্যকর করতে আলাদা enforcement integration প্রয়োজন।',
              style: TextStyle(color: _muted, fontSize: 12, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}
