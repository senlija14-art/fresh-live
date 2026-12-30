
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OwnerWithdrawalManagementScreen extends StatefulWidget {
  const OwnerWithdrawalManagementScreen({super.key});

  @override
  State<OwnerWithdrawalManagementScreen> createState() =>
      _OwnerWithdrawalManagementScreenState();
}

class _OwnerWithdrawalManagementScreenState
    extends State<OwnerWithdrawalManagementScreen> {
  static const Color _background = Color(0xFF160B2B);
  static const Color _panel = Color(0xFF281344);
  static const Color _purple = Color(0xFF873BDB);
  static const Color _bright = Color(0xFFB56BFF);
  static const Color _gold = Color(0xFFFFD36A);

  final SupabaseClient _db = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();

  List<Map<String, dynamic>> _requests = [];
  bool _loading = true;
  bool _busy = false;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    if (mounted) setState(() => _loading = true);
    try {
      var query = _db.from('fresh_live_owner_withdrawals').select();
      if (_filter != 'all') query = query.eq('status', _filter);
      final rows = await query.order('created_at', ascending: false).limit(300);
      if (!mounted) return;
      setState(() {
        _requests = List<Map<String, dynamic>>.from(rows);
      });
    } catch (e) {
      _message('উত্তোলনের তালিকা আনা যায়নি: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  String _statusText(String status) {
    switch (status) {
      case 'approved':
        return 'অনুমোদিত';
      case 'rejected':
        return 'বাতিল';
      case 'paid':
        return 'পেমেন্ট সম্পন্ন';
      default:
        return 'অপেক্ষমাণ';
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.lightBlueAccent;
      case 'rejected':
        return Colors.redAccent;
      case 'paid':
        return Colors.greenAccent;
      default:
        return _gold;
    }
  }

  Future<void> _review(
    Map<String, dynamic> request, {
    required String decision,
  }) async {
    final id = request['id'].toString();
    final noteController = TextEditingController();
    XFile? proof;

    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: _panel,
          title: Text(
            decision == 'approved'
                ? 'উত্তোলন অনুমোদন'
                : decision == 'rejected'
                    ? 'উত্তোলন বাতিল'
                    : 'পেমেন্ট সম্পন্ন করুন',
            style: const TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'পরিমাণ: ${request['amount']} ${request['currency'] ?? 'BDT'}',
                  style: const TextStyle(color: _gold),
                ),
                const SizedBox(height: 8),
                Text(
                  'মাধ্যম: ${request['method'] ?? '—'}\n'
                  'অ্যাকাউন্ট: ${request['account_name'] ?? '—'}\n'
                  'নম্বর: ${request['account_number'] ?? '—'}',
                  style: const TextStyle(color: Colors.white70, height: 1.5),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  maxLines: 3,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: decision == 'rejected'
                        ? 'বাতিলের কারণ (অবশ্যই লিখুন)'
                        : 'Owner-এর নোট (ঐচ্ছিক)',
                    labelStyle: const TextStyle(color: Colors.white60),
                    filled: true,
                    fillColor: _background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                if (decision == 'paid') ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final selected = await _picker.pickImage(
                        source: ImageSource.gallery,
                        imageQuality: 85,
                      );
                      if (selected != null) {
                        setDialogState(() => proof = selected);
                      }
                    },
                    icon: const Icon(Icons.add_photo_alternate),
                    label: Text(
                      proof == null
                          ? 'পেমেন্ট স্ক্রিনশট নির্বাচন'
                          : 'স্ক্রিনশট নির্বাচিত: ${proof!.name}',
                    ),
                  ),
                  const Text(
                    'পেমেন্টের প্রমাণের ছবি না দিলে Paid করা যাবে না।',
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('ফিরে যান'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    decision == 'rejected' ? Colors.redAccent : _purple,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (decision == 'rejected' &&
                    noteController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('বাতিলের কারণ লিখুন।')),
                  );
                  return;
                }
                if (decision == 'paid' && proof == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('পেমেন্ট স্ক্রিনশট নির্বাচন করুন।'),
                    ),
                  );
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('নিশ্চিত করুন'),
            ),
          ],
        ),
      ),
    );

    if (accepted != true) {
      noteController.dispose();
      return;
    }

    setState(() => _busy = true);
    try {
      String? proofUrl;

      if (decision == 'paid' && proof != null) {
        final Uint8List bytes = await proof!.readAsBytes();

        if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
          throw Exception('স্ক্রিনশট ৫ MB-এর কম হতে হবে।');
        }

        final userId = request['user_id'].toString();
        final ext =
            proof!.name.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
        final mime = ext == 'png' ? 'image/png' : 'image/jpeg';

        final path =
            '$userId/$id/${DateTime.now().millisecondsSinceEpoch}.$ext';

        await _db.storage
            .from('fresh-live-withdrawal-proofs')
            .uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(
                contentType: mime,
                upsert: false,
              ),
            );

        proofUrl = path;
      }

      await _db.rpc('fresh_live_owner_review_withdrawal', params: {
        'p_request_id': id,
        'p_decision': decision,
        'p_owner_note': noteController.text.trim(),
        'p_payment_proof_url': proofUrl,
      });

      _message(
        decision == 'approved'
            ? 'উত্তোলন অনুমোদন করা হয়েছে।'
            : decision == 'rejected'
                ? 'উত্তোলন বাতিল করা হয়েছে।'
                : 'পেমেন্ট সম্পন্ন এবং স্ক্রিনশট সংরক্ষণ করা হয়েছে।',
      );

      await _loadRequests();
    } catch (e) {
      _message('কাজটি সম্পন্ন হয়নি: $e');
    } finally {
      noteController.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showProof(Map<String, dynamic> request) async {
    final path = request['payment_proof_url']?.toString();

    if (path == null || path.isEmpty) {
      _message('এই অনুরোধে কোনো পেমেন্ট স্ক্রিনশট নেই।');
      return;
    }

    try {
      final url = await _db.storage
          .from('fresh-live-withdrawal-proofs')
          .createSignedUrl(path, 60 * 60);

      if (!mounted) return;

      showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: _panel,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'পেমেন্ট প্রমাণ',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'ছবিটি লোড করা যায়নি।',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('বন্ধ করুন'),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      _message('স্ক্রিনশট খোলা যায়নি: $e');
    }
  }

  Widget _requestCard(Map<String, dynamic> row) {
    final status = (row['status'] ?? 'pending').toString();
    final closed = status == 'rejected' || status == 'paid';
    final created =
        DateTime.tryParse(row['created_at']?.toString() ?? '');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _purple.withOpacity(.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${row['amount']} ${row['currency'] ?? 'BDT'}',
                  style: const TextStyle(
                    color: _gold,
                    fontWeight: FontWeight.w900,
                    fontSize: 19,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _statusColor(status).withOpacity(.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _statusText(status),
                  style: TextStyle(
                    color: _statusColor(status),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'User ID: ${row['user_id']}\n'
            'মাধ্যম: ${row['method'] ?? '—'}\n'
            'নাম: ${row['account_name'] ?? '—'}\n'
            'অ্যাকাউন্ট: ${row['account_number'] ?? '—'}',
            style: const TextStyle(
              color: Colors.white70,
              height: 1.5,
            ),
          ),
          if ((row['user_note'] ?? '').toString().isNotEmpty)
            Text(
              'User নোট: ${row['user_note']}',
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 11,
              ),
            ),
          if ((row['owner_note'] ?? '').toString().isNotEmpty)
            Text(
              'Owner নোট: ${row['owner_note']}',
              style: const TextStyle(
                color: Colors.orangeAccent,
                fontSize: 11,
              ),
            ),
          if (created != null)
            Text(
              'সময়: ${created.toLocal()}',
              style: const TextStyle(
                color: Colors.white38,
                fontSize: 10,
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              if (!closed)
                TextButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _review(row, decision: 'approved'),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Approve'),
                ),
              if (!closed)
                TextButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _review(row, decision: 'rejected'),
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Reject'),
                ),
              if (status == 'approved')
                ElevatedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _review(row, decision: 'paid'),
                  icon: const Icon(Icons.receipt_long),
                  label: const Text('Paid + Screenshot'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _purple,
                    foregroundColor: Colors.white,
                  ),
                ),
              if ((row['payment_proof_url'] ?? '').toString().isNotEmpty)
                TextButton.icon(
                  onPressed: () => _showProof(row),
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('স্ক্রিনশট দেখুন'),
                ),
            ],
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
        backgroundColor: _panel,
        foregroundColor: Colors.white,
        title: const Text('Wallet & Withdrawal'),
        actions: [
          IconButton(
            onPressed: _loading || _busy ? null : _loadRequests,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: DropdownButtonFormField<String>(
              value: _filter,
              dropdownColor: _panel,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'অনুরোধের অবস্থা',
                labelStyle: const TextStyle(color: Colors.white60),
                filled: true,
                fillColor: _panel,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'all',
                  child: Text('সব অনুরোধ'),
                ),
                DropdownMenuItem(
                  value: 'pending',
                  child: Text('অপেক্ষমাণ'),
                ),
                DropdownMenuItem(
                  value: 'approved',
                  child: Text('অনুমোদিত'),
                ),
                DropdownMenuItem(
                  value: 'rejected',
                  child: Text('বাতিল'),
                ),
                DropdownMenuItem(
                  value: 'paid',
                  child: Text('পেমেন্ট সম্পন্ন'),
                ),
              ],
              onChanged: _busy
                  ? null
                  : (value) {
                      if (value == null) return;
                      setState(() => _filter = value);
                      _loadRequests();
                    },
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: _bright),
                  )
                : RefreshIndicator(
                    onRefresh: _loadRequests,
                    color: _bright,
                    child: _requests.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 100),
                              Center(
                                child: Text(
                                  'কোনো উত্তোলন অনুরোধ পাওয়া যায়নি।',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _requests.length,
                            itemBuilder: (_, index) =>
                                _requestCard(_requests[index]),
                          ),
                  ),
          ),
          if (_busy)
            const LinearProgressIndicator(
              color: _bright,
              backgroundColor: _panel,
            ),
        ],
      ),
    );
  }
}
