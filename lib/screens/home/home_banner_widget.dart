
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Home page banner carousel.
/// Automatically loads active banners from Supabase.
class HomeBannerCarousel extends StatefulWidget {
  const HomeBannerCarousel({super.key});

  @override
  State<HomeBannerCarousel> createState() =>
      _HomeBannerCarouselState();
}

class _HomeBannerCarouselState extends State<HomeBannerCarousel> {
  final PageController _pageController = PageController();

  List<Map<String, dynamic>> _banners = [];
  Timer? _slideTimer;
  Timer? _refreshTimer;
  int _currentPage = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBanners();

    // নতুন ব্যানার থাকলে নির্দিষ্ট সময় পর পর পরিবর্তন হবে।
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _loadBanners(),
    );
  }

  @override
  void dispose() {
    _slideTimer?.cancel();
    _refreshTimer?.cancel();
    _pageController.dispose();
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

      final banners = List<Map<String, dynamic>>.from(result);

      setState(() {
        _banners = banners;
        _loading = false;
        _currentPage = 0;
      });

      _startSlider();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });
    }
  }

  void _startSlider() {
    _slideTimer?.cancel();

    if (_banners.length < 2) return;

    _slideTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) {
        if (!mounted || !_pageController.hasClients) return;

        final nextPage = (_currentPage + 1) % _banners.length;

        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 550),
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
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFB9FF75),
          width: 1.5,
        ),
        color: const Color(0xFF008B45),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.20),
            blurRadius: 7,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: _loading
          ? const Center(
              child: CircularProgressIndicator(
                color: Colors.white,
              ),
            )
          : _banners.isEmpty
              ? _defaultBanner()
              : Stack(
                  children: [
                    PageView.builder(
                      controller: _pageController,
                      itemCount: _banners.length,
                      onPageChanged: (index) {
                        setState(() {
                          _currentPage = index;
                        });
                      },
                      itemBuilder: (context, index) {
                        final url =
                            (_banners[index]['image_url'] ?? '')
                                .toString();

                        return Image.network(
                          url,
                          width: double.infinity,
                          height: 125,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) {
                            return _defaultBanner();
                          },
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
                            (index) {
                              return AnimatedContainer(
                                duration: const Duration(
                                  milliseconds: 250,
                                ),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                width: _currentPage == index ? 17 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: _currentPage == index
                                      ? Colors.white
                                      : Colors.white54,
                                  borderRadius:
                                      BorderRadius.circular(10),
                                ),
                              );
                            },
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
            SizedBox(height: 3),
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

/// This screen is intended to be opened only by the app owner.
/// Supabase RLS also checks the owner's email.
class OwnerBannerManagerScreen extends StatefulWidget {
  const OwnerBannerManagerScreen({super.key});

  @override
  State<OwnerBannerManagerScreen> createState() =>
      _OwnerBannerManagerScreenState();
}

class _OwnerBannerManagerScreenState
    extends State<OwnerBannerManagerScreen> {
  bool _uploading = false;
  final ImagePicker _picker = ImagePicker();

  Future<void> _chooseAndUploadBanners() async {
    if (_uploading) return;

    try {
      final pickedImages = await _picker.pickMultiImage(
        imageQuality: 90,
      );

      if (pickedImages.isEmpty) return;

      if (pickedImages.length < 2 || pickedImages.length > 3) {
        _showMessage('অনুগ্রহ করে ২ অথবা ৩টি ছবি নির্বাচন করুন।');
        return;
      }

      setState(() {
        _uploading = true;
      });

      final supabase = Supabase.instance.client;

      // আগের ব্যানারগুলোর তথ্য আগে রাখা হচ্ছে।
      final oldRows = await supabase
          .from('home_banners')
          .select('id, storage_path');

      final newRows = <Map<String, dynamic>>[];
      final uploadedPaths = <String>[];

      try {
        for (int i = 0; i < pickedImages.length; i++) {
          final file = pickedImages[i];
          final bytes = await file.readAsBytes();

          final originalName = file.name.toLowerCase();

          String extension = 'jpg';
          String contentType = 'image/jpeg';

          if (originalName.endsWith('.png')) {
            extension = 'png';
            contentType = 'image/png';
          } else if (originalName.endsWith('.webp')) {
            extension = 'webp';
            contentType = 'image/webp';
          } else if (originalName.endsWith('.gif')) {
            extension = 'gif';
            contentType = 'image/gif';
          } else if (originalName.endsWith('.jpeg')) {
            extension = 'jpeg';
          }

          final path =
              'banner_${DateTime.now().microsecondsSinceEpoch}_$i.$extension';

          await supabase.storage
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

          final imageUrl = supabase.storage
              .from('home-banners')
              .getPublicUrl(path);

          newRows.add({
            'image_url': imageUrl,
            'storage_path': path,
            'display_order': i + 1,
            'is_active': true,
          });
        }

        // নতুন ছবি সফলভাবে আপলোড হওয়ার পর নতুন রেকর্ড যোগ হবে।
        await supabase.from('home_banners').insert(newRows);

        // নতুন ব্যানার যোগ হওয়ার পর আগের রেকর্ড মুছে ফেলা হবে।
        for (final oldRow in oldRows) {
          final id = oldRow['id'];
          await supabase
              .from('home_banners')
              .delete()
              .eq('id', id);
        }

        // আগের ছবিগুলো Storage থেকে মুছে ফেলা হবে।
        final oldPaths = oldRows
            .map((row) => row['storage_path'])
            .whereType<String>()
            .where((path) => path.isNotEmpty)
            .toList();

        if (oldPaths.isNotEmpty) {
          await supabase.storage
              .from('home-banners')
              .remove(oldPaths);
        }

        if (!mounted) return;

        _showMessage('নতুন ব্যানার সফলভাবে আপলোড হয়েছে।');
        Navigator.pop(context, true);
      } catch (e) {
        // নতুন ব্যানার সংরক্ষণ ব্যর্থ হলে আপলোড করা ফাইলগুলো পরিষ্কার।
        if (uploadedPaths.isNotEmpty) {
          try {
            await supabase.storage
                .from('home-banners')
                .remove(uploadedPaths);
          } catch (_) {}
        }

        rethrow;
      }
    } catch (e) {
      if (mounted) {
        _showMessage('ব্যানার আপলোড করা যায়নি: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploading = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home Banner Management'),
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
                'Home Page Banner',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'একসাথে ২ অথবা ৩টি ছবি নির্বাচন করো। '
                'নতুন ছবি আপলোড হলে আগের ব্যানারগুলো পরিবর্তিত হবে।',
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
                        : '২–৩টি ব্যানার ছবি নির্বাচন করো',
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
