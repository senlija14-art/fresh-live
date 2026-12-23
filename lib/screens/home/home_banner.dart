import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomeBanner extends StatefulWidget {
  const HomeBanner({super.key});

  @override
  State<HomeBanner> createState() => _HomeBannerState();
}

class _HomeBannerState extends State<HomeBanner> {
  static const String _ownerEmail = 'taigarbd1990@gmail.com';
  static const String _tableName = 'home_banners';
  static const String _bucketName = 'home-banners';

  static const Color _darkGreen = Color(0xFF003D25);
  static const Color _mainGreen = Color(0xFF008B45);
  static const Color _gold = Color(0xFFFFD45C);

  final SupabaseClient _supabase = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();

  Timer? _slideTimer;
  int _currentIndex = 0;
  bool _isUploading = false;

  bool get _isOwner {
    final email = _supabase.auth.currentUser?.email?.toLowerCase().trim();
    return email == _ownerEmail;
  }

  @override
  void initState() {
    super.initState();
    _slideTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _currentIndex++;
        });
      }
    });
  }

  @override
  void dispose() {
    _slideTimer?.cancel();
    super.dispose();
  }

  Stream<List<Map<String, dynamic>>> _bannerStream() {
    return _supabase
        .from(_tableName)
        .stream(primaryKey: ['id'])
        .order('sort_order');
  }

  Future<void> _openManager() async {
    if (!_isOwner || !mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _darkGreen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Home Banner Management',
                  style: TextStyle(
                    color: _gold,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isUploading
                        ? null
                        : () {
                            Navigator.pop(sheetContext);
                            _chooseAndUploadImages();
                          },
                    icon: const Icon(Icons.photo_library),
                    label: const Text('ছবি যোগ / পরিবর্তন করুন (সর্বোচ্চ ৪টি)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: _darkGreen,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isUploading
                        ? null
                        : () {
                            Navigator.pop(sheetContext);
                            _removeAllBanners();
                          },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('সব ব্যানার ছবি মুছে ফেলুন'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.redAccent),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _chooseAndUploadImages() async {
    if (!_isOwner || _isUploading) return;

    try {
      final picked = await _picker.pickMultiImage(
        imageQuality: 88,
        maxWidth: 1800,
      );

      if (picked.isEmpty) return;

      final images = picked.take(4).toList();
      if (picked.length > 4 && mounted) {
        _showMessage('সর্বোচ্চ ৪টি ছবি নেওয়া হবে।');
      }

      setState(() => _isUploading = true);

      final newRows = <Map<String, dynamic>>[];

      for (var i = 0; i < images.length; i++) {
        final image = images[i];
        final extension = image.name.contains('.')
            ? image.name.split('.').last.toLowerCase()
            : 'jpg';
        final safeExtension = RegExp(r'^[a-z0-9]+$').hasMatch(extension)
            ? extension
            : 'jpg';
        final storagePath =
            'banner_${DateTime.now().microsecondsSinceEpoch}_$i.$safeExtension';

        final bytes = await image.readAsBytes();
        await _supabase.storage.from(_bucketName).uploadBinary(
              storagePath,
              bytes,
              fileOptions: FileOptions(
                upsert: true,
                contentType: _contentType(safeExtension),
              ),
            );

        final publicUrl =
            _supabase.storage.from(_bucketName).getPublicUrl(storagePath);

        newRows.add({
          'image_url': publicUrl,
          'sort_order': i,
        });
      }

      await _supabase.from(_tableName).delete().neq(
            'id',
            '00000000-0000-0000-0000-000000000000',
          );
      await _supabase.from(_tableName).insert(newRows);

      if (mounted) {
        setState(() {
          _currentIndex = 0;
          _isUploading = false;
        });
        _showMessage('ব্যানারের ছবি আপডেট হয়েছে।');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _isUploading = false);
        _showMessage('ছবি আপলোড হয়নি: $error');
      }
    }
  }

  String _contentType(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }

  Future<void> _removeAllBanners() async {
    if (!_isOwner || _isUploading) return;

    try {
      setState(() => _isUploading = true);
      await _supabase.from(_tableName).delete().neq(
            'id',
            '00000000-0000-0000-0000-000000000000',
          );

      if (mounted) {
        setState(() {
          _currentIndex = 0;
          _isUploading = false;
        });
        _showMessage('সব ব্যানার ছবি সরানো হয়েছে।');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _isUploading = false);
        _showMessage('ছবি মুছতে সমস্যা হয়েছে: $error');
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _mainGreen,
      ),
    );
  }

  Widget _defaultBanner() {
    return Container(
      width: double.infinity,
      height: 125,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF00C853),
            Color(0xFF008B45),
            Color(0xFF004D32),
          ],
        ),
      ),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Live Together',
              style: TextStyle(
                color: Color(0xFFFFF49A),
                fontSize: 23,
                fontWeight: FontWeight.w900,
                shadows: [
                  Shadow(
                    color: Colors.black54,
                    blurRadius: 4,
                    offset: Offset(1, 2),
                  ),
                ],
              ),
            ),
            Text(
              'Be Happy',
              style: TextStyle(
                color: Colors.white,
                fontSize: 27,
                fontWeight: FontWeight.w900,
                shadows: [
                  Shadow(
                    color: Colors.black54,
                    blurRadius: 4,
                    offset: Offset(1, 2),
                  ),
                ],
              ),
            ),
            SizedBox(height: 3),
            Text(
              'FRESH LIVE',
              style: TextStyle(
                color: Color(0xFFFFD45C),
                fontWeight: FontWeight.w900,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 125,
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(10, 9, 10, 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _darkGreen,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFB9FF75), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _mainGreen.withOpacity(0.22),
            blurRadius: 7,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _bannerStream(),
        builder: (context, snapshot) {
          final banners = snapshot.data ?? const <Map<String, dynamic>>[];
          final urls = banners
              .map((row) => (row['image_url'] ?? '').toString())
              .where((url) => url.isNotEmpty)
              .toList();

          final content = urls.isEmpty
              ? _defaultBanner()
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  child: Image.network(
                    urls[_currentIndex % urls.length],
                    key: ValueKey(urls[_currentIndex % urls.length]),
                    width: double.infinity,
                    height: 125,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        _defaultBanner(),
                  ),
                );

          return Stack(
            fit: StackFit.expand,
            children: [
              content,
              if (urls.length > 1)
                Positioned(
                  bottom: 7,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(urls.length, (index) {
                      final active = _currentIndex % urls.length == index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: active ? 16 : 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: active ? _gold : Colors.white70,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }),
                  ),
                ),
              if (_isOwner)
                Positioned(
                  top: 7,
                  right: 7,
                  child: Material(
                    color: Colors.black.withOpacity(0.62),
                    shape: const CircleBorder(
                      side: BorderSide(color: _gold, width: 1.2),
                    ),
                    child: IconButton(
                      onPressed: _isUploading ? null : _openManager,
                      tooltip: 'Manage banner images',
                      icon: _isUploading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _gold,
                              ),
                            )
                          : const Icon(
                              Icons.edit,
                              color: _gold,
                              size: 19,
                            ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
