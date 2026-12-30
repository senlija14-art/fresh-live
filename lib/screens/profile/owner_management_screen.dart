import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'staff_management_screen.dart';

class OwnerManagementScreen extends StatefulWidget {
  const OwnerManagementScreen({super.key});

  @override
  State<OwnerManagementScreen> createState() => _OwnerManagementScreenState();
}

class _OwnerManagementScreenState extends State<OwnerManagementScreen> {
  static const String _ownerEmail = 'taigarbd1990@gmail.com';
  static const Color _background = Color(0xFF160B2B);
  static const Color _panel = Color(0xFF281344);
  static const Color _purple = Color(0xFF873BDB);
  static const Color _bright = Color(0xFFB56BFF);
  static const Color _gold = Color(0xFFFFD36A);

  final SupabaseClient _db = Supabase.instance.client;
  bool _checking = true;
  bool _allowed = false;

  @override
  void initState() {
    super.initState();
    _checkOwner();
  }

  Future<void> _checkOwner() async {
    final user = _db.auth.currentUser;
    bool allowed = user != null &&
        (user.email ?? '').toLowerCase() == _ownerEmail.toLowerCase();
    if (allowed) {
      try {
        allowed = await _db.rpc('fresh_live_is_owner') == true;
      } catch (_) {
        allowed = false;
      }
    }
    if (!mounted) return;
    setState(() {
      _allowed = allowed;
      _checking = false;
    });
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> _openStaffManagement() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StaffManagementScreen()),
    );
  }

  Future<void> _openCoinSellers() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CoinSellerManagementScreen()),
    );
  }

  void _notConnected(String title) {
    _message('$title বিভাগটি এখনো Supabase-এর সঙ্গে যুক্ত করা হয়নি।');
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        backgroundColor: _background,
        body: Center(child: CircularProgressIndicator(color: _bright)),
      );
    }

    if (!_allowed) {
      return Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          title: const Text('Owner Management'),
          backgroundColor: _panel,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'এই Dashboard শুধু App Owner-এর জন্য।',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _panel,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Owner Management',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                colors: [Color(0xFF6B2BB7), Color(0xFF35145E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: _bright.withOpacity(.55)),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _gold.withOpacity(.16),
                    shape: BoxShape.circle,
                    border: Border.all(color: _gold, width: 1.5),
                  ),
                  child: const Icon(Icons.workspace_premium,
                      color: _gold, size: 27),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('FRESH LIVE',
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.bold)),
                      SizedBox(height: 3),
                      Text('OWNER CONTROL CENTER',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w900)),
                      SizedBox(height: 4),
                      Text('সম্পূর্ণ অ্যাপ পরিচালনার কেন্দ্র',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 10)),
                    ],
                  ),
                ),
                const Text('OWNER',
                    style: TextStyle(
                        color: _gold,
                        fontWeight: FontWeight.w900,
                        fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'MANAGEMENT MODULES',
            style: TextStyle(
                color: _bright,
                fontWeight: FontWeight.w900,
                fontSize: 11,
                letterSpacing: 1.2),
          ),
          const SizedBox(height: 9),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: 1.65,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _tile('Staff Management', 'স্টাফ নিয়োগ ও দায়িত্ব',
                  Icons.admin_panel_settings, _openStaffManagement,
                  accent: _gold),
              _tile('User Management', 'ইউজার নিয়ন্ত্রণ', Icons.people_alt,
                  () => _notConnected('User Management')),
              _tile('Room Management', 'রুম ও হোস্ট নিয়ন্ত্রণ',
                  Icons.meeting_room, () => _notConnected('Room Management')),
              _tile('Coin Management', 'কয়েন ও ব্যালেন্স',
                  Icons.monetization_on, () => _notConnected('Coin Management'),
                  accent: _gold),
              _tile('Coin Sellers', 'সেলার নিয়োগ ও নিয়ন্ত্রণ',
                  Icons.storefront, _openCoinSellers,
                  accent: _gold),
              _tile('Gift Management', 'গিফট ও মূল্য', Icons.card_giftcard,
                  () => _notConnected('Gift Management')),
              _tile('VIP Management', 'VIP / SVIP সুবিধা',
                  Icons.workspace_premium,
                  () => _notConnected('VIP Management')),
              _tile('Agency Management', 'এজেন্সি ও হোস্ট', Icons.apartment,
                  () => _notConnected('Agency Management')),
              _tile('Wallet & Withdrawal', 'ওয়ালেট ও উত্তোলন',
                  Icons.account_balance_wallet,
                  () => _notConnected('Wallet & Withdrawal')),
              _tile('Reports & Security', 'রিপোর্ট ও নিরাপত্তা', Icons.shield,
                  () => _notConnected('Reports & Security')),
              _tile('App Settings', 'অ্যাপ কনফিগারেশন', Icons.tune,
                  () => _notConnected('App Settings')),
              _tile('Activity Log', 'ম্যানেজমেন্ট কার্যক্রম', Icons.history,
                  () => _notConnected('Activity Log')),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _purple.withOpacity(.5)),
            ),
            child: const Text(
              'নিরাপত্তা: Coin Seller নিয়োগ, কয়েন বরাদ্দ ও ফেরত নেওয়ার কাজ Owner যাচাইসহ Supabase RPC দিয়ে সম্পন্ন হয়।',
              style:
                  TextStyle(color: Colors.white70, fontSize: 10, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap, {
    Color accent = _bright,
  }) {
    return Material(
      color: _panel,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: _purple.withOpacity(.42)),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withOpacity(.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accent, size: 19),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 8.5)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right,
                  color: Colors.white38, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class CoinSellerManagementScreen extends StatefulWidget {
  const CoinSellerManagementScreen({super.key});

  @override
  State<CoinSellerManagementScreen> createState() =>
      _CoinSellerManagementScreenState();
}

class _CoinSellerManagementScreenState
    extends State<CoinSellerManagementScreen> {
  static const Color _background = Color(0xFF160B2B);
  static const Color _panel = Color(0xFF281344);
  static const Color _purple = Color(0xFF873BDB);
  static const Color _bright = Color(0xFFB56BFF);
  static const Color _gold = Color(0xFFFFD36A);

  final SupabaseClient _db = Supabase.instance.client;
  final TextEditingController _publicId = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _note = TextEditingController();

  List<Map<String, dynamic>> _sellers = [];
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadSellers();
  }

  @override
  void dispose() {
    _publicId.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _errorText(Object error) {
    final value = error.toString();
    return value.replaceFirst('Exception: ', '');
  }

  Future<void> _loadSellers() async {
    if (mounted) setState(() => _loading = true);
    try {
      final result = await _db.rpc('fresh_live_owner_list_coin_sellers');
      final rows = (result as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (!mounted) return;
      setState(() => _sellers = rows);
    } catch (e) {
      _showMessage('Seller তালিকা আনা যায়নি: ${_errorText(e)}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _appointSeller() async {
    final id = _publicId.text.trim();
    if (id.isEmpty) {
      _showMessage('Seller-এর Public ID লিখুন।');
      return;
    }
    setState(() => _busy = true);
    try {
      await _db.rpc('fresh_live_owner_set_coin_seller', params: {
        'p_public_id': id,
        'p_active': true,
      });
      _publicId.clear();
      _showMessage('Coin Seller সফলভাবে নিয়োগ করা হয়েছে।');
      await _loadSellers();
    } catch (e) {
      _showMessage('নিয়োগ করা যায়নি: ${_errorText(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _revokeSeller(Map<String, dynamic> seller) async {
    final id = (seller['public_id'] ?? '').toString();
    final name = (seller['display_name'] ?? id).toString();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('Seller বাতিল করবেন?',
            style: TextStyle(color: Colors.white)),
        content: Text('$name ($id)-এর Seller দায়িত্ব বাতিল হবে।',
            style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('না')),
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('বাতিল করুন',
                  style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      await _db.rpc('fresh_live_owner_set_coin_seller', params: {
        'p_public_id': id,
        'p_active': false,
      });
      _showMessage('Seller দায়িত্ব বাতিল করা হয়েছে।');
      await _loadSellers();
    } catch (e) {
      _showMessage('বাতিল করা যায়নি: ${_errorText(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showCoinDialog(
      Map<String, dynamic> seller, bool returnCoins) async {
    _amount.clear();
    _note.clear();
    final id = (seller['public_id'] ?? '').toString();
    final title = returnCoins ? 'কয়েন ফেরত নিন' : 'কয়েন বরাদ্দ করুন';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: Text(title, style: const TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Seller: ${seller['display_name']} ($id)',
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 12),
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'কয়েনের পরিমাণ',
                labelStyle: TextStyle(color: Colors.white70),
                enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: _bright)),
              ),
            ),
            TextField(
              controller: _note,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'নোট (ঐচ্ছিক)',
                labelStyle: TextStyle(color: Colors.white70),
                enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: _bright)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('বন্ধ করুন')),
          ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _purple),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('নিশ্চিত করুন')),
        ],
      ),
    );
    if (confirmed != true) return;
    final amount = int.tryParse(_amount.text.trim());
    if (amount == null || amount <= 0) {
      _showMessage('সঠিক কয়েনের পরিমাণ লিখুন।');
      return;
    }
    setState(() => _busy = true);
    try {
      await _db.rpc('fresh_live_owner_adjust_seller_coins', params: {
        'p_public_id': id,
        'p_amount': amount,
        'p_return': returnCoins,
        'p_note': _note.text.trim(),
      });
      _showMessage(returnCoins
          ? 'Seller-এর কয়েন ফেরত নেওয়া হয়েছে।'
          : 'Seller-এর কাছে কয়েন বরাদ্দ করা হয়েছে।');
      await _loadSellers();
    } catch (e) {
      _showMessage('লেনদেন সম্পন্ন হয়নি: ${_errorText(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showTransactions(Map<String, dynamic> seller) async {
    final id = (seller['public_id'] ?? '').toString();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => FutureBuilder<dynamic>(
        future: _db.rpc('fresh_live_owner_seller_transactions', params: {
          'p_public_id': id,
          'p_limit': 100,
        }),
        builder: (context, snapshot) {
          Widget body;
          if (snapshot.connectionState != ConnectionState.done) {
            body = const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                  child: CircularProgressIndicator(color: _bright)),
            );
          } else if (snapshot.hasError) {
            body = Padding(
              padding: const EdgeInsets.all(16),
              child: Text('তথ্য পাওয়া যায়নি: ${snapshot.error}',
                  style: const TextStyle(color: Colors.white70)),
            );
          } else {
            final rows = (snapshot.data as List)
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
            body = rows.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('এখনো কোনো লেনদেন নেই।',
                        style: TextStyle(color: Colors.white70)),
                  )
                : SizedBox(
                    width: double.maxFinite,
                    height: 360,
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: rows.length,
                      separatorBuilder: (_, __) =>
                          const Divider(color: Colors.white12),
                      itemBuilder: (_, index) {
                        final row = rows[index];
                        final type = (row['transaction_type'] ?? '').toString();
                        final returned = type == 'owner_return';
                        return ListTile(
                          dense: true,
                          title: Text(
                            returned ? 'কয়েন ফেরত' : 'কয়েন বরাদ্দ',
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            '${row['note'] ?? ''}\n${row['created_at'] ?? ''}',
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 10),
                          ),
                          trailing: Text(
                            '${returned ? '-' : '+'}${row['amount']}',
                            style: TextStyle(
                              color: returned
                                  ? Colors.orangeAccent
                                  : Colors.greenAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                    ),
                  );
          }
          return AlertDialog(
            backgroundColor: _panel,
            title: Text('লেনদেন • $id',
                style: const TextStyle(color: Colors.white, fontSize: 15)),
            content: body,
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('বন্ধ করুন')),
            ],
          );
        },
      ),
    );
  }

  Widget _summaryCard(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _purple.withOpacity(.45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _gold, size: 20),
            const SizedBox(height: 7),
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 17)),
            Text(title,
                style: const TextStyle(color: Colors.white60, fontSize: 10)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCount =
        _sellers.where((e) => e['status'] == 'active').length;
    final totalCoins = _sellers.fold<int>(
        0, (sum, e) => sum + ((e['coin_balance'] as num?)?.toInt() ?? 0));

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _panel,
        foregroundColor: Colors.white,
        title: const Text('Coin Seller Management',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            onPressed: _loading ? null : _loadSellers,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _loadSellers,
            color: _purple,
            child: ListView(
              padding: const EdgeInsets.all(13),
              children: [
                Row(
                  children: [
                    _summaryCard('Active Sellers', '$activeCount',
                        Icons.storefront),
                    const SizedBox(width: 8),
                    _summaryCard('Seller Stock', '$totalCoins',
                        Icons.monetization_on),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: _purple.withOpacity(.5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('নতুন Coin Seller নিয়োগ',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 14)),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _publicId,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'User Public ID',
                          labelStyle:
                              const TextStyle(color: Colors.white60),
                          prefixIcon: const Icon(Icons.badge, color: _bright),
                          filled: true,
                          fillColor: _background,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(11),
                              borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _busy ? null : _appointSeller,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _purple,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: const Icon(Icons.person_add_alt_1),
                          label: const Text('Seller নিয়োগ করুন'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text('SELLER LIST',
                    style: TextStyle(
                        color: _bright,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1)),
                const SizedBox(height: 8),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(
                        child: CircularProgressIndicator(color: _bright)),
                  )
                else if (_sellers.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.circular(13)),
                    child: const Text('এখনো কোনো Coin Seller নিয়োগ করা হয়নি।',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70)),
                  )
                else
                  ..._sellers.map((seller) {
                    final active = seller['status'] == 'active';
                    final id = (seller['public_id'] ?? '—').toString();
                    final balance =
                        (seller['coin_balance'] as num?)?.toInt() ?? 0;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 9),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: _purple.withOpacity(.4)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: _purple.withOpacity(.3),
                                child: const Icon(Icons.storefront,
                                    color: _bright),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        (seller['display_name'] ?? 'Seller')
                                            .toString(),
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold)),
                                    Text('ID: $id',
                                        style: const TextStyle(
                                            color: Colors.white60,
                                            fontSize: 11)),
                                    Text(active ? 'ACTIVE' : 'REVOKED',
                                        style: TextStyle(
                                            color: active
                                                ? Colors.greenAccent
                                                : Colors.redAccent,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 10)),
                                  ],
                                ),
                              ),
                              Text('$balance',
                                  style: const TextStyle(
                                      color: _gold,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16)),
                            ],
                          ),
                          const Divider(color: Colors.white12),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            alignment: WrapAlignment.center,
                            children: [
                              TextButton.icon(
                                onPressed: _busy || !active
                                    ? null
                                    : () => _showCoinDialog(seller, false),
                                icon: const Icon(Icons.add_circle_outline,
                                    size: 16),
                                label: const Text('কয়েন দিন'),
                              ),
                              TextButton.icon(
                                onPressed: _busy || !active
                                    ? null
                                    : () => _showCoinDialog(seller, true),
                                icon: const Icon(Icons.remove_circle_outline,
                                    size: 16),
                                label: const Text('ফেরত নিন'),
                              ),
                              TextButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => _showTransactions(seller),
                                icon: const Icon(Icons.receipt_long, size: 16),
                                label: const Text('লেনদেন'),
                              ),
                              TextButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => active
                                        ? _revokeSeller(seller)
                                        : _reactivateSeller(id),
                                icon: Icon(
                                    active ? Icons.person_off : Icons.person_add,
                                    size: 16),
                                label: Text(active ? 'বাতিল' : 'আবার চালু'),
                              ),
                            ],
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'মোট বরাদ্দ: ${seller['total_allocated'] ?? 0}  •  ফেরত: ${seller['total_returned'] ?? 0}',
                              style: const TextStyle(
                                  color: Colors.white54, fontSize: 10),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
          if (_busy)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                  color: _bright, backgroundColor: _panel),
            ),
        ],
      ),
    );
  }

  Future<void> _reactivateSeller(String publicId) async {
    setState(() => _busy = true);
    try {
      await _db.rpc('fresh_live_owner_set_coin_seller', params: {
        'p_public_id': publicId,
        'p_active': true,
      });
      _showMessage('Seller আবার চালু করা হয়েছে।');
      await _loadSellers();
    } catch (e) {
      _showMessage('চালু করা যায়নি: ${_errorText(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
