
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';

class MomentScreen extends StatefulWidget {
  const MomentScreen({super.key});

  @override
  State<MomentScreen> createState() => _MomentScreenState();
}

class _MomentScreenState extends State<MomentScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _moments = [];

  @override
  void initState() {
    super.initState();
    _loadMoments();
  }

  Future<void> _loadMoments() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await Supabase.instance.client
          .from('moments')
          .select()
          .order('created_at', ascending: false)
          .limit(100);

      if (!mounted) return;

      setState(() {
        _moments = List<Map<String, dynamic>>.from(result);
        _loading = false;
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.message;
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

  String _value(
    Map<String, dynamic> moment,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = moment[key];
      if (value != null && value.toString().isNotEmpty) {
        return value.toString();
      }
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'MOMENT',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadMoments,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadMoments,
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return ListView(
        children: [
          const SizedBox(height: 110),
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 48,
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: FilledButton(
              onPressed: _loadMoments,
              child: const Text('আবার চেষ্টা করো'),
            ),
          ),
        ],
      );
    }

    if (_moments.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 125),
          Icon(
            Icons.dynamic_feed_outlined,
            color: AppColors.mutedText,
            size: 58,
          ),
          SizedBox(height: 14),
          Center(
            child: Text(
              'এখনো কোনো Moment নেই',
              style: TextStyle(
                color: AppColors.mutedText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: _moments.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final moment = _moments[index];

        final caption = _value(
          moment,
          ['caption', 'content', 'text'],
        );

        final imageUrl = _value(
          moment,
          ['image_url', 'photo_url', 'media_url'],
        );

        final userName = _value(
          moment,
          ['display_name', 'user_name', 'username'],
        );

        final createdAt = _value(
          moment,
          ['created_at'],
        );

        return Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.deepPurple,
                  child: Icon(
                    Icons.person_rounded,
                    color: AppColors.gold,
                  ),
                ),
                title: Text(
                  userName.isEmpty ? 'Fresh Live User' : userName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(createdAt),
              ),
              if (imageUrl.isNotEmpty)
                Image.network(
                  imageUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox(
                    height: 160,
                    child: Center(
                      child: Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
              if (caption.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(caption),
                ),
            ],
          ),
        );
      },
    );
  }
}
