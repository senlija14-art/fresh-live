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

  bool _checking = true;
  bool _allowed = false;

  @override
  void initState() {
    super.initState();
    _checkOwner();
  }

  Future<void> _checkOwner() async {
    final user = Supabase.instance.client.auth.currentUser;
    final email = (user?.email ?? '').toLowerCase();
    if (!mounted) return;
    setState(() {
      _allowed = user != null && email == _ownerEmail.toLowerCase();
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
      MaterialPageRoute(
        builder: (_) => const StaffManagementScreen(),
      ),
    );
  }

  void _notConnected(String title) {
    _message('$title বিভাগটি পরবর্তী ধাপে নিরাপদ Supabase backend-এর সঙ্গে যুক্ত করা হবে।');
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        backgroundColor: _background,
        body: Center(
          child: CircularProgressIndicator(color: _bright),
        ),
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
                  child: const Icon(Icons.workspace_premium, color: _gold, size: 27),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('FRESH LIVE', style: TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
                      SizedBox(height: 3),
                      Text('OWNER CONTROL CENTER', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
                      SizedBox(height: 4),
                      Text('সম্পূর্ণ অ্যাপ পরিচালনার কেন্দ্র', style: TextStyle(color: Colors.white70, fontSize: 10)),
                    ],
                  ),
                ),
                const Text('OWNER', style: TextStyle(color: _gold, fontWeight: FontWeight.w900, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'MANAGEMENT MODULES',
            style: TextStyle(color: _bright, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.2),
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
              _tile('Staff Management', 'স্টাফ নিয়োগ ও দায়িত্ব', Icons.admin_panel_settings, _openStaffManagement, accent: _gold),
              _tile('User Management', 'ইউজার নিয়ন্ত্রণ', Icons.people_alt, () => _notConnected('User Management')),
              _tile('Room Management', 'রুম ও হোস্ট নিয়ন্ত্রণ', Icons.meeting_room, () => _notConnected('Room Management')),
              _tile('Coin Management', 'কয়েন ও ব্যালেন্স', Icons.monetization_on, () => _notConnected('Coin Management'), accent: _gold),
              _tile('Coin Sellers', 'সেলার নিয়োগ ও নিয়ন্ত্রণ', Icons.storefront, () => _notConnected('Coin Sellers'), accent: _gold),
              _tile('Gift Management', 'গিফট ও মূল্য', Icons.card_giftcard, () => _notConnected('Gift Management')),
              _tile('VIP Management', 'VIP / SVIP সুবিধা', Icons.workspace_premium, () => _notConnected('VIP Management')),
              _tile('Agency Management', 'এজেন্সি ও হোস্ট', Icons.apartment, () => _notConnected('Agency Management')),
              _tile('Wallet & Withdrawal', 'ওয়ালেট ও উত্তোলন', Icons.account_balance_wallet, () => _notConnected('Wallet & Withdrawal')),
              _tile('Reports & Security', 'রিপোর্ট ও নিরাপত্তা', Icons.shield, () => _notConnected('Reports & Security')),
              _tile('App Settings', 'অ্যাপ কনফিগারেশন', Icons.tune, () => _notConnected('App Settings')),
              _tile('Activity Log', 'ম্যানেজমেন্ট কার্যক্রম', Icons.history, () => _notConnected('Activity Log')),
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
              'নিরাপত্তা: Coin Seller নিয়োগ, কয়েন বরাদ্দ/ফেরত এবং Wallet পরিবর্তন অবশ্যই Owner যাচাইসহ Supabase RPC দিয়ে করতে হবে। এই স্ক্রিনে backend যুক্ত না হওয়া পর্যন্ত সংশ্লিষ্ট বাটনগুলো কোনো আর্থিক পরিবর্তন করবে না।',
              style: TextStyle(color: Colors.white70, fontSize: 10, height: 1.45),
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
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white60, fontSize: 8.5)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white38, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
