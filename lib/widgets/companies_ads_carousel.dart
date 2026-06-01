import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tawalaapp/services/companies_ads_service.dart';

/// Carrusel de banners desde Firebase Storage (`companies/`).
class CompaniesAdsCarousel extends StatefulWidget {
  const CompaniesAdsCarousel({Key? key}) : super(key: key);

  @override
  State<CompaniesAdsCarousel> createState() => _CompaniesAdsCarouselState();
}

class _CompaniesAdsCarouselState extends State<CompaniesAdsCarousel> {
  List<String> _imageUrls = [];
  bool _loading = true;
  bool _failed = false;
  int _currentPage = 0;
  PageController? _pageController;
  Timer? _autoTimer;

  @override
  void initState() {
    super.initState();
    _loadAds();
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _pageController?.dispose();
    super.dispose();
  }

  Future<void> _loadAds() async {
    try {
      final urls = await CompaniesAdsService.loadBannerImageUrls();
      if (!mounted) return;

      if (urls.isEmpty) {
        setState(() {
          _loading = false;
          _imageUrls = [];
          _failed = false;
        });
        return;
      }

    _pageController = PageController();
    _startAutoScroll(urls.length);

      setState(() {
        _imageUrls = urls;
        _loading = false;
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
        _imageUrls = [];
      });
    }
  }

  void _startAutoScroll(int count) {
    _autoTimer?.cancel();
    if (count <= 1) return;

    _autoTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _pageController == null || !_pageController!.hasClients) {
        return;
      }
      final next = (_currentPage + 1) % count;
      _pageController!.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Publicidad',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 10),
          _buildBody(),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return Container(
        height: 160,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (_failed || _imageUrls.isEmpty) {
      return Container(
        height: 100,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          'No hay publicidad disponible',
          style: TextStyle(color: Colors.grey.shade600),
        ),
      );
    }

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 160,
            width: double.infinity,
            child: PageView.builder(
              controller: _pageController,
              itemCount: _imageUrls.length,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (context, index) {
                return Image.network(
                  _imageUrls[index],
                  fit: BoxFit.cover,
                  width: double.infinity,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      color: Colors.grey.shade200,
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  },
                  errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey.shade200,
                    child: const Icon(Icons.broken_image_outlined),
                  ),
                );
              },
            ),
          ),
        ),
        if (_imageUrls.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_imageUrls.length, (index) {
              final active = index == _currentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 18 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: active ? Colors.pinkAccent : Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(8),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}
