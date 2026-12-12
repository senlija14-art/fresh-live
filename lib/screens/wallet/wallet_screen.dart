
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color gold = Color(0xFFFFD45C);

  final SupabaseClient supabase = Supabase.instance.client;

  bool isLoading = true;
  String? errorMessage;

  int coinBalance = 0;
  int totalEarned = 0;
  int totalSpent = 0;

  List<Map<String, dynamic>> transactions = [];

  @override
  void initState() {
    super.initState();
    loadWallet();
  }

  Future<void> loadWallet() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception('প্রথমে লগইন করুন।');
      }

      var profile = await supabase
          .from('profiles')
          .select('coin_balance')
          .eq('user_id', user.id)
          .maybeSingle();

      // নতুন অ্যাকাউন্ট হলে ১ লাখ ডেমো কয়েন তৈরি হবে।
      if (profile == null) {
        await supabase.from('profiles').upsert({
          'user_id': user.id,
          'coin_balance': 100000,
        }, onConflict: 'user_id');

        profile = await supabase
            .from('profiles')
            .select('coin_balance')
            .eq('user_id', user.id)
            .single();
      }

      final balance = profile['coin_balance'];
      final newBalance = balance is num ? balance.toInt() : 0;

      final received = await supabase
          .from('gift_transactions')
          .select('coin_amount')
          .eq('receiver_id', user.id);

      final sent = await supabase
          .from('gift_transactions')
          .select('coin_amount')
          .eq('sender_id', user.id);

      final receivedTotal = (received as List).fold<int>(
        0,
        (sum, item) =>
            sum + ((item['coin_amount'] as num?)?.toInt() ?? 0),
      );

      final sentTotal = (sent as List).fold<int>(
        0,
        (sum, item) =>
            sum + ((item['coin_amount'] as num?)?.toInt() ?? 0),
      );

      final recent = await supabase
          .from('gift_transactions')
          .select(
            'sender_id, receiver_id, room_id, gift_name, coin_amount, created_at',
          )
          .or('sender_id.eq.${user.id},receiver_id.eq.${user.id}')
          .order('created_at', ascending: false)
          .limit(20);

      if (!mounted) return;

      setState(() {
        coinBalance = newBalance;
        totalEarned = receivedTotal;
        totalSpent = sentTotal;
        transactions = List<Map<String, dynamic>>.from(recent);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'ওয়ালেটের তথ্য লোড করা যায়নি। আবার চেষ্টা করুন।';
      });
    }
  }

  String formatCoins(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      appBar: AppBar(
        title: const Text('My Wallet'),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadWallet,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 45,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: loadWallet,
                          child: const Text('আবার চেষ্টা করুন'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadWallet,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [mainGreen, darkGreen],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: gold),
                          ),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.account_balance_wallet,
                                color: gold,
                                size: 48,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'My Coin Balance',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${formatCoins(coinBalance)} Coins',
                                style: const TextStyle(
                                  color: gold,
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Expanded(
                                    child: _balanceItem(
                                      'Total Earned',
                                      formatCoins(totalEarned),
                                    ),
                                  ),
                                  Expanded(
                                    child: _balanceItem(
                                      'Total Spent',
                                      formatCoins(totalSpent),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: mainGreen.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.card_giftcard,
                                color: mainGreen,
                                size: 30,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Demo Coins Active',
                                      style: TextStyle(
                                        color: darkGreen,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'এখন কয়েন কেনার জন্য টাকা লাগবে না। '
                                      'গিফট পাঠানো ও পাওয়ার মাধ্যমে '
                                      'কয়েনের হিসাব আপডেট হবে।',
                                      style: TextStyle(
                                        color: Colors.black54,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        const Text(
                          'Recent Transactions',
                          style: TextStyle(
                            color: darkGreen,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        if (transactions.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Column(
                              children: [
                                Icon(
                                  Icons.receipt_long,
                                  color: mainGreen,
                                  size: 40,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'No transactions yet',
                                  style: TextStyle(
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ...transactions.map((transaction) {
                            final userId =
                                supabase.auth.currentUser?.id;

                            final isReceived =
                                transaction['receiver_id'] == userId;

                            final amount =
                                (transaction['coin_amount'] as num?)
                                        ?.toInt() ??
                                    0;

                            final giftName =
                                transaction['gift_name']?.toString() ??
                                    'Gift';

                            return Card(
                              color: Colors.white,
                              margin: const EdgeInsets.only(bottom: 9),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: isReceived
                                      ? Colors.green.shade50
                                      : Colors.orange.shade50,
                                  child: Icon(
                                    isReceived
                                        ? Icons.call_received
                                        : Icons.call_made,
                                    color: isReceived
                                        ? Colors.green
                                        : Colors.orange,
                                  ),
                                ),
                                title: Text(
                                  giftName,
                                  style: const TextStyle(
                                    color: darkGreen,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  isReceived
                                      ? 'Gift received'
                                      : 'Gift sent',
                                ),
                                trailing: Text(
                                  '${isReceived ? '+' : '-'}${formatCoins(amount)}',
                                  style: TextStyle(
                                    color: isReceived
                                        ? Colors.green
                                        : Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _balanceItem(String title, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
