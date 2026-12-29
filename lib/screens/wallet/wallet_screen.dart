import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  static const Color darkGreen = Color(0xFF00271D);
  static const Color panelGreen = Color(0xFF063C2B);
  static const Color mainGreen = Color(0xFF159653);
  static const Color gold = Color(0xFFFFD447);
  static const Color cardColor = Color(0xFF1B3036);

  final SupabaseClient supabase = Supabase.instance.client;

  bool isLoading = true;
  String? errorMessage;
  int coinBalance = 0;
  int totalEarned = 0;
  int totalSpent = 0;
  int totalCommission = 0;
  List<Map<String, dynamic>> transactions = [];

  static const List<Map<String, dynamic>> rechargePackages = [
    {'diamonds': 90000, 'price': 1},
    {'diamonds': 450000, 'price': 5},
    {'diamonds': 1350000, 'price': 15},
    {'diamonds': 1800000, 'price': 20},
    {'diamonds': 2700000, 'price': 30},
    {'diamonds': 4500000, 'price': 50},
  ];

  @override
  void initState() {
    super.initState();
    loadWallet();
  }

  int _number(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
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

      final rows = await supabase
          .from('gift_transactions')
          .select(
            'sender_id, receiver_id, room_id, gift_name, coin_amount, '
            'app_commission_amount, receiver_coin_amount, created_at',
          )
          .or('sender_id.eq.${user.id},receiver_id.eq.${user.id}')
          .order('created_at', ascending: false)
          .limit(200);

      final list = List<Map<String, dynamic>>.from(rows);
      int earned = 0;
      int spent = 0;
      int commission = 0;

      for (final row in list) {
        final amount = _number(row['coin_amount']);
        if (row['receiver_id'] == user.id) {
          final netAmount = row['receiver_coin_amount'] == null
              ? (amount * 70 ~/ 100)
              : _number(row['receiver_coin_amount']);
          earned += netAmount > 0 ? netAmount : (amount * 70 ~/ 100);
        }
        if (row['sender_id'] == user.id) {
          spent += amount;
        }
        commission += _number(row['app_commission_amount']);
      }

      if (!mounted) return;
      setState(() {
        coinBalance = _number(profile?['coin_balance']);
        totalEarned = earned;
        totalSpent = spent;
        totalCommission = commission;
        transactions = list;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String formatCoins(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
  }

  void _openHistory() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WalletHistoryScreen(
          transactions: transactions,
          currentUserId: supabase.auth.currentUser?.id ?? '',
          formatCoins: formatCoins,
        ),
      ),
    );
  }

  void _openIncome() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WalletIncomeScreen(
          totalEarned: totalEarned,
          totalCommission: totalCommission,
          transactions: transactions,
          currentUserId: supabase.auth.currentUser?.id ?? '',
          formatCoins: formatCoins,
        ),
      ),
    );
  }

  void _openRecharge() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WalletRechargeScreen(
          packages: rechargePackages,
          formatCoins: formatCoins,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: darkGreen,
      appBar: AppBar(
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back_ios_new, color: gold),
        ),
        title: const Text(
          'My Wallet',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton.icon(
            onPressed: _openHistory,
            icon: const Icon(Icons.history, color: Colors.white),
            label: const Text('History', style: TextStyle(color: Colors.white)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: gold))
          : errorMessage != null
              ? _errorView()
              : RefreshIndicator(
                  onRefresh: loadWallet,
                  color: mainGreen,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _balanceCard(),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: _actionButton(
                                icon: Icons.diamond,
                                title: 'Recharge',
                                color: const Color(0xFF111F31),
                                onTap: _openRecharge,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _actionButton(
                                icon: Icons.savings,
                                title: 'My Income',
                                color: panelGreen,
                                onTap: _openIncome,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        _bestPlanBanner(),
                        const SizedBox(height: 22),
                        const Text(
                          'Best Recharge Plan',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: rechargePackages.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.82,
                          ),
                          itemBuilder: (context, index) {
                            final item = rechargePackages[index];
                            return _packageCard(
                              _number(item['diamonds']),
                              _number(item['price']),
                            );
                          },
                        ),
                        const SizedBox(height: 22),
                        _recentTransactions(),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
            const SizedBox(height: 12),
            Text(
              errorMessage ?? 'Wallet load failed',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: loadWallet,
              child: const Text('আবার চেষ্টা করুন'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _balanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF239C50), Color(0xFF07542F), Color(0xFF08713E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: gold, width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.diamond, color: gold, size: 76),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                  decoration: BoxDecoration(
                    color: darkGreen.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Text(
                    'My Diamonds',
                    style: TextStyle(color: Colors.white, fontSize: 15),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  formatCoins(coinBalance),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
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

  Widget _actionButton({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: gold, size: 25),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bestPlanBanner() {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _openRecharge,
        child: Container(
          height: 170,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [Color(0xFF7625C9), Color(0xFF4A168E), Color(0xFF168C83)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: gold.withValues(alpha: 0.7)),
          ),
          child: Stack(
            children: [
              Positioned(
                left: -22,
                top: 18,
                child: Transform.rotate(
                  angle: -0.65,
                  child: Container(
                    color: gold,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 30,
                      vertical: 5,
                    ),
                    child: const Text(
                      'BEST PLAN',
                      style: TextStyle(
                        color: Color(0xFF613300),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 18, 48),
                child: Row(
                  children: [
                    const Icon(Icons.diamond, color: gold, size: 78),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Best Recharge Plan',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'X 900000',
                            style: TextStyle(
                              color: gold,
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: darkGreen,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Text(
                        '\$10',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.17),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(15),
                    ),
                  ),
                  child: const Center(
                    child: Text(
                      'Purchase Recharge Plan   ››',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _packageCard(int diamonds, int price) {
    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _showPaymentNotice(diamonds, price),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(5, 12, 5, 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Icon(Icons.diamond, color: gold, size: 48),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatCoins(diamonds),
                  style: const TextStyle(
                    color: gold,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF087B65), Color(0xFF35A84D)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  '\$$price',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPaymentNotice(int diamonds, int price) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: panelGreen,
        title: const Text(
          'Recharge package',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          '${formatCoins(diamonds)} Diamonds — \$$price\n\n'
          'Payment gateway এখনো সংযুক্ত হয়নি। পেমেন্ট চালু হলে এই প্যাকেজ '
          'নিরাপদভাবে কেনা যাবে। এখন কোনো টাকা কাটা বা কয়েন যোগ হবে না।',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('ঠিক আছে', style: TextStyle(color: gold)),
          ),
        ],
      ),
    );
  }

  Widget _recentTransactions() {
    final recent = transactions.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Transactions',
              style: TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: _openHistory,
              child: const Text('See all', style: TextStyle(color: gold)),
            ),
          ],
        ),
        if (recent.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              children: [
                Icon(Icons.receipt_long, color: gold, size: 38),
                SizedBox(height: 8),
                Text(
                  'No transactions yet',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          )
        else
          ...recent.map((item) => _transactionTile(
                item,
                supabase.auth.currentUser?.id ?? '',
                formatCoins,
              )),
      ],
    );
  }

  static Widget _transactionTile(
    Map<String, dynamic> item,
    String userId,
    String Function(int) format,
  ) {
    final received = item['receiver_id'] == userId;
    final amount = _numberStatic(item['coin_amount']);
    final name = item['gift_name']?.toString() ?? 'Gift';
    final storedNet = _numberStatic(item['receiver_coin_amount']);
    final net = storedNet > 0 ? storedNet : amount * 70 ~/ 100;
    final shown = received ? net : amount;

    return Card(
      color: cardColor,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: received
              ? Colors.green.withValues(alpha: 0.2)
              : Colors.orange.withValues(alpha: 0.2),
          child: Icon(
            received ? Icons.call_received : Icons.call_made,
            color: received ? Colors.greenAccent : Colors.orangeAccent,
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          received ? 'Gift received · 70% payout' : 'Gift sent',
          style: const TextStyle(color: Colors.white60),
        ),
        trailing: Text(
          '${received ? '+' : '-'}${format(shown)}',
          style: TextStyle(
            color: received ? Colors.greenAccent : Colors.orangeAccent,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  static int _numberStatic(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class WalletRechargeScreen extends StatelessWidget {
  const WalletRechargeScreen({
    super.key,
    required this.packages,
    required this.formatCoins,
  });

  final List<Map<String, dynamic>> packages;
  final String Function(int) formatCoins;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF00271D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00271D),
        foregroundColor: Colors.white,
        title: const Text('Recharge'),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: packages.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 1.15,
        ),
        itemBuilder: (context, index) {
          final diamonds = (packages[index]['diamonds'] as num).toInt();
          final price = (packages[index]['price'] as num).toInt();
          return InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              showDialog<void>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Payment not connected'),
                  content: Text(
                    '${formatCoins(diamonds)} Diamonds for \$$price. '
                    'Payment gateway সংযুক্ত হলে কেনাকাটা চালু হবে।',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1B3036),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFFFD447)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.diamond,
                      color: Color(0xFFFFD447), size: 52),
                  const SizedBox(height: 8),
                  Text(
                    formatCoins(diamonds),
                    style: const TextStyle(
                      color: Color(0xFFFFD447),
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '\$$price',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class WalletIncomeScreen extends StatelessWidget {
  const WalletIncomeScreen({
    super.key,
    required this.totalEarned,
    required this.totalCommission,
    required this.transactions,
    required this.currentUserId,
    required this.formatCoins,
  });

  final int totalEarned;
  final int totalCommission;
  final List<Map<String, dynamic>> transactions;
  final String currentUserId;
  final String Function(int) formatCoins;

  @override
  Widget build(BuildContext context) {
    final received = transactions
        .where((item) => item['receiver_id'] == currentUserId)
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFF00271D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00271D),
        foregroundColor: Colors.white,
        title: const Text('My Income'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF159653), Color(0xFF063C2B)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFFFD447)),
            ),
            child: Column(
              children: [
                const Icon(Icons.savings,
                    color: Color(0xFFFFD447), size: 48),
                const SizedBox(height: 8),
                const Text('Total Gift Income',
                    style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 6),
                Text(
                  '${formatCoins(totalEarned)} Diamonds',
                  style: const TextStyle(
                    color: Color(0xFFFFD447),
                    fontWeight: FontWeight.bold,
                    fontSize: 27,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'গিফটের ৩০% অ্যাপ কমিশন বাদ দিয়ে ৭০% আয় হিসাব করা হয়েছে।',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1B3036),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text('Recorded app commission',
                      style: TextStyle(color: Colors.white70)),
                ),
                Text(
                  formatCoins(totalCommission),
                  style: const TextStyle(
                    color: Color(0xFFFFD447),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Received Gifts',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          if (received.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('এখনো কোনো গিফট ইনকাম নেই।',
                  style: TextStyle(color: Colors.white70)),
            )
          else
            ...received.map((item) {
              final amount = (item['coin_amount'] as num?)?.toInt() ?? 0;
              final storedNet =
                  (item['receiver_coin_amount'] as num?)?.toInt() ?? 0;
              final net = storedNet > 0 ? storedNet : amount * 70 ~/ 100;
              return Card(
                color: const Color(0xFF1B3036),
                child: ListTile(
                  leading: const Icon(Icons.card_giftcard,
                      color: Color(0xFFFFD447)),
                  title: Text(
                    item['gift_name']?.toString() ?? 'Gift',
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    'Gross: ${formatCoins(amount)} · Net: ${formatCoins(net)}',
                    style: const TextStyle(color: Colors.white60),
                  ),
                  trailing: Text(
                    '+${formatCoins(net)}',
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.bold,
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

class WalletHistoryScreen extends StatelessWidget {
  const WalletHistoryScreen({
    super.key,
    required this.transactions,
    required this.currentUserId,
    required this.formatCoins,
  });

  final List<Map<String, dynamic>> transactions;
  final String currentUserId;
  final String Function(int) formatCoins;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF00271D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00271D),
        foregroundColor: Colors.white,
        title: const Text('Wallet History'),
      ),
      body: transactions.isEmpty
          ? const Center(
              child: Text(
                'No transactions yet',
                style: TextStyle(color: Colors.white70),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: transactions.length,
              itemBuilder: (context, index) {
                final item = transactions[index];
                return _WalletHistoryTile(
                  item: item,
                  currentUserId: currentUserId,
                  formatCoins: formatCoins,
                );
              },
            ),
    );
  }
}

class _WalletHistoryTile extends StatelessWidget {
  const _WalletHistoryTile({
    required this.item,
    required this.currentUserId,
    required this.formatCoins,
  });

  final Map<String, dynamic> item;
  final String currentUserId;
  final String Function(int) formatCoins;

  @override
  Widget build(BuildContext context) {
    final received = item['receiver_id'] == currentUserId;
    final gross = (item['coin_amount'] as num?)?.toInt() ?? 0;
    final storedNet =
        (item['receiver_coin_amount'] as num?)?.toInt() ?? 0;
    final net = storedNet > 0 ? storedNet : gross * 70 ~/ 100;
    final amount = received ? net : gross;
    final createdAt = DateTime.tryParse(item['created_at']?.toString() ?? '');
    final dateText = createdAt == null
        ? ''
        : '${createdAt.day.toString().padLeft(2, '0')}/'
            '${createdAt.month.toString().padLeft(2, '0')}/'
            '${createdAt.year}';

    return Card(
      color: const Color(0xFF1B3036),
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: received
              ? Colors.green.withValues(alpha: 0.2)
              : Colors.orange.withValues(alpha: 0.2),
          child: Icon(
            received ? Icons.call_received : Icons.call_made,
            color: received ? Colors.greenAccent : Colors.orangeAccent,
          ),
        ),
        title: Text(
          item['gift_name']?.toString() ?? 'Gift',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          '${received ? 'Gift received (70%)' : 'Gift sent (100%)'}'
          '${dateText.isEmpty ? '' : ' · $dateText'}',
          style: const TextStyle(color: Colors.white60),
        ),
        trailing: Text(
          '${received ? '+' : '-'}${formatCoins(amount)}',
          style: TextStyle(
            color: received ? Colors.greenAccent : Colors.orangeAccent,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
