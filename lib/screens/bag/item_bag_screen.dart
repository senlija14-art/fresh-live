
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';

class ItemBagScreen extends StatefulWidget {
  const ItemBagScreen({super.key});

  @override
  State<ItemBagScreen> createState() => _ItemBagScreenState();
}

class _ItemBagScreenState extends State<ItemBagScreen> {
  static const List<String> frames = [
    'Royal Queen',
    'Diamond Star',
    'Golden Dragon',
    'Angel Princess',
    'Love Infinity',
    'Phoenix Queen',
    'Galaxy Emperor',
    'Ice Princess',
    'Neon Legend',
  ];

  String _selectedFrame = '';
  bool _loading = true;
  bool _saving = false;
  String? _error;

  SupabaseClient get _client => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _loadBag();
  }

  Future<void> _loadBag() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      setState(() {
        _loading = false;
        _error = 'Please login again.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await _client
          .from('profiles')
          .select('selected_frame')
          .eq('id', user.id)
          .maybeSingle();

      if (!mounted) return;

      if (result == null) {
        setState(() {
          _error = 'Profile not found.';
          _loading = false;
        });
        return;
      }

      setState(() {
        _selectedFrame =
            (result['selected_frame'] ?? '').toString();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _activateFrame(String frame) async {
    final user = _client.auth.currentUser;

    if (user == null || _saving) return;

    setState(() => _saving = true);

    try {
      await _client
          .from('profiles')
          .update({'selected_frame': frame})
          .eq('id', user.id);

      if (!mounted) return;

      setState(() {
        _selectedFrame = frame;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$frame selected as active frame.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not activate frame: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _frameCard(String frame) {
    final active = _selectedFrame == frame;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active
              ? AppColors.gold
              : AppColors.gold.withValues(alpha: 0.35),
          width: active ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.crop_portrait_rounded,
              size: 42,
              color: active
                  ? AppColors.gold
                  : AppColors.purple,
            ),
            const SizedBox(height: 9),
            Text(
              frame,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: const TextStyle(
                color: AppColors.deepPurple,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _saving || active
                    ? null
                    : () => _activateFrame(frame),
                child: Text(
                  active ? 'Active' : 'Activate',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Bag'),
        backgroundColor: AppColors.surface,
        actions: [
          IconButton(
            onPressed: _loadBag,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _loadBag,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: AppColors.gold,
                        ),
                      ),
                      child: Text(
                        'Active Frame: ${_selectedFrame.isEmpty ? 'None' : _selectedFrame}',
                        style: const TextStyle(
                          color: AppColors.deepPurple,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Profile Frames',
                          style: TextStyle(
                            color: AppColors.deepPurple,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: frames.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.9,
                        ),
                        itemBuilder: (context, index) {
                          return _frameCard(frames[index]);
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}
