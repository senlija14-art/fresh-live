
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomeBannerCarousel extends StatefulWidget {
  const HomeBannerCarousel({super.key});

  @override
  State<HomeBannerCarousel> createState() =>
      _HomeBannerCarouselState();
}

class _HomeBannerCarouselState extends State<HomeBannerCarousel> {
  final PageController _controller = PageController();

  List<Map<String, dynamic>> _banners = [];
  Timer? _slideTimer;
  Timer? _refreshTimer;

  int _currentPage = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBanners();

    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _loadBanners(),
    );
  }

  @override
  void dispose() {
    _slideTimer?.cancel();
    _refreshTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadBanners() async {
    try {
      final result = await Supabase.instance.client
          .from('home_banners')
          .select('id, image_url, display_order')
          .eq('is_active', true)
          .order('display_order');

      if (!mounted) return;

      setState(() {
        _banners = List<Map<String, dynamic>>.from(result);
        _loading = false;
        _currentPage = 0;
      });

      if (_controller.hasClients) {
        _controller.jumpToPage(0);
      }

      _startSlider();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      debugPrint('Banner loading error: $e');
    }
  }

  void _startSlider() {
    _slideTimer?.cancel();

    if (_banners.length < 2) return;

    _slideTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) {
        if (!mounted || !_controller.hasClients) return;

        final next = (_currentPage + 1) % _banners.length;

        _controller.animateToPage(
          next,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 125,
      margin: const EdgeInsets.fromLTRB(10, 9, 10, 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF008B45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFB9FF75),
          width: 1.5,
        ),
      ),
      child: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.white),
            )
          : _banners.isEmpty
              ? _defaultBanner()
              : Stack(
                  children: [
                    PageView.builder(
                      controller: _controller,
                      itemCount: _banners.length,
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      itemBuilder: (context, index) {
                        final url =
                            (_banners[index]['image_url'] ?? '')
                                .toString();

                        return Image.network(
                          url,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: 125,
                          errorBuilder: (_, __, ___) =>
                              _defaultBanner(),
                        );
                      },
                    ),
                    if (_banners.length > 1)
                      Positioned(
                        bottom: 7,
                        left: 0,
                        right: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            _banners.length,
                            (index) => AnimatedContainer(
                              duration:
                                  const Duration(milliseconds: 250),
                              margin: const EdgeInsets.symmetric(
                                horizontal: 3,
                              ),
                              width: _currentPage == index ? 17 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: _currentPage == index
                                    ? Colors.white
                                    : Colors.white54,
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }

  Widget _defaultBanner() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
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
              ),
            ),
            Text(
              'Be Happy',
              style: TextStyle(
                color: Colors.white,
                fontSize: 27,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              'FRESH LIVE',
              style: TextStyle(
                color: Color(0xFFB9FF75),
                fontWeight: FontWeight.w900,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OwnerBannerManagerScreen extends StatefulWidget {
  const OwnerBannerManagerScreen({super.key});

  @override
  State<OwnerBannerManagerScreen> createState() =>
      _OwnerBannerManagerScreenState();
}

class _OwnerBannerManagerScreenState
    extends State<OwnerBannerManagerScreen> {
  final ImagePicker _picker = ImagePicker();

  bool _uploading = false;

  void _message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _chooseAndUploadBanners() async {
    if (_uploading) return;

    try {
      final images = await _picker.pickMultiImage(
        imageQuality: 90,
      );

      if (images.isEmpty) return;

      if (images.length > 3) {
        _message('সর্বোচ্চ ৩টি ছবি নির্বাচন করতে পারবে।');
        return;
      }

      setState(() => _uploading = true);

      final db = Supabase.instance.client;

      // আগের ব্যানারের তথ্য সংগ্রহ
      final oldRows = await db
          .from('home_banners')
          .select('id, storage_path');

      final uploadedPaths = <String>[];
      final newRows = <Map<String, dynamic>>[];

      try {
        for (int i = 0; i < images.length; i++) {
          final file = images[i];
          final bytes = await file.readAsBytes();

          final name = file.name.toLowerCase();

          String extension = 'jpg';
          String contentType = 'image/jpeg';

          if (name.endsWith('.png')) {
            extension = 'png';
            contentType = 'image/png';
          } else if (name.endsWith('.webp')) {
            extension = 'webp';
            contentType = 'image/webp';
          } else if (name.endsWith('.gif')) {
            extension = 'gif';
            contentType = 'image/gif';
          } else if (name.endsWith('.jpeg')) {
            extension = 'jpeg';
          }

          final path =
              'banner_${DateTime.now().microsecondsSinceEpoch}_$i.$extension';

          // Storage-এ ছবি আপলোড
          await db.storage
              .from('home-banners')
              .uploadBinary(
                path,
                bytes,
                fileOptions: FileOptions(
                  contentType: contentType,
                  upsert: false,
                ),
              );

          uploadedPaths.add(path);

          final publicUrl = db.storage
              .from('home-banners')
              .getPublicUrl(path);

          newRows.add({
            'image_url': publicUrl,
            'storage_path': path,
            'display_order': i + 1,
            'is_active': true,
          });
        }

        // নতুন ছবির তথ্য Database-এ সংরক্ষণ
        await db.from('home_banners').insert(newRows);

        // নতুন ছবি সফল হলে পুরোনো রেকর্ড মুছে ফেলা
        for (final row in oldRows) {
          await db
              .from('home_banners')
              .delete()
              .eq('id', row['id']);
        }

        // পুরোনো ছবি Storage থেকে মুছে ফেলা
        final oldPaths = oldRows
            .map((row) => row['storage_path'])
            .whereType<String>()
            .where((path) => path.isNotEmpty)
            .toList();

        if (oldPaths.isNotEmpty) {
          await db.storage
              .from('home-banners')
              .remove(oldPaths);
        }

        if (!mounted) return;

        _message('ব্যানার সফলভাবে আপলোড হয়েছে!');
        Navigator.pop(context, true);
      } catch (e) {
        // ব্যর্থ হলে নতুন আপলোড করা ছবি পরিষ্কার
        if (uploadedPaths.isNotEmpty) {
          try {
            await db.storage
                .from('home-banners')
                .remove(uploadedPaths);
          } catch (_) {}
        }

        rethrow;
      }
    } catch (e) {
      _message('আপলোড ব্যর্থ হয়েছে: $e');
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ব্যানার ম্যানেজমেন্ট'),
        backgroundColor: const Color(0xFF004D32),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.photo_library,
                size: 75,
                color: Color(0xFF20D99A),
              ),
              const SizedBox(height: 18),
              const Text(
                'হোম পেজ ব্যানার',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '১টি, ২টি অথবা ৩টি ছবি নির্বাচন করতে পারবে। '
                'নতুন ছবি আপলোড হলে আগের ব্যানার পরিবর্তিত হবে।',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed:
                      _uploading ? null : _chooseAndUploadBanners,
                  icon: _uploading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.add_photo_alternate),
                  label: Text(
                    _uploading
                        ? 'আপলোড হচ্ছে...'
                        : 'ছবি নির্বাচন ও আপলোড',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF20D99A),
                    foregroundColor: Colors.black,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
