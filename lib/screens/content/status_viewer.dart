import 'package:flutter/material.dart';
import 'package:tawalaapp/services/status_service.dart';
import 'package:video_player/video_player.dart';

class StatusViewerScreen extends StatefulWidget {
  final UserStatusGroup group;

  const StatusViewerScreen({
    Key? key,
    required this.group,
  }) : super(key: key);

  @override
  State<StatusViewerScreen> createState() => _StatusViewerScreenState();
}

class _StatusViewerScreenState extends State<StatusViewerScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _slideDuration = Duration(seconds: 6);

  late final PageController _pageController;
  late final AnimationController _progressController;
  VideoPlayerController? _videoController;
  int _currentIndex = 0;
  bool _isPaused = false;
  bool _mediaReady = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _progressController = AnimationController(
      vsync: this,
      duration: _slideDuration,
    )..addStatusListener(_onProgressStatus);

    _loadAndStart(0);
  }

  void _onProgressStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_isPaused) {
      _goToNext();
    }
  }

  @override
  void dispose() {
    _progressController.removeStatusListener(_onProgressStatus);
    _progressController.dispose();
    _videoController?.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadAndStart(int index) async {
    setState(() => _mediaReady = false);
    _progressController.stop();
    _progressController.reset();

    await _initMedia(index);

    if (!mounted) return;
    setState(() => _mediaReady = true);
    if (!_isPaused) {
      _progressController.forward(from: 0);
    }
  }

  Future<void> _initMedia(int index) async {
    await _videoController?.dispose();
    _videoController = null;

    if (!mounted) return;
    final status = widget.group.statuses[index];
    if (status.type == 'video') {
      final controller =
          VideoPlayerController.networkUrl(Uri.parse(status.mediaUrl));
      await controller.initialize();
      if (!mounted) return;
      _videoController = controller;
      if (!_isPaused) {
        controller.play();
      }
    }
    if (mounted) setState(() {});
  }

  void _pauseStory() {
    if (_isPaused) return;
    _isPaused = true;
    _progressController.stop();
    _videoController?.pause();
    setState(() {});
  }

  void _resumeStory() {
    if (!_isPaused) return;
    _isPaused = false;
    if (_mediaReady && !_progressController.isCompleted) {
      _progressController.forward();
    }
    _videoController?.play();
    setState(() {});
  }

  void _goToNext() {
    if (!mounted) return;
    if (_currentIndex < widget.group.statuses.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    } else {
      Navigator.pop(context);
    }
  }

  void _onPageChanged(int index) {
    setState(() => _currentIndex = index);
    _loadAndStart(index);
  }

  String _timeAgo(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inHours > 0) return 'hace ${diff.inHours} h';
    if (diff.inMinutes > 0) return 'hace ${diff.inMinutes} min';
    return 'ahora';
  }

  Widget _buildProgressBars() {
    return AnimatedBuilder(
      animation: _progressController,
      builder: (context, _) {
        return Row(
          children: List.generate(widget.group.statuses.length, (i) {
            double value = 0;
            if (i < _currentIndex) {
              value = 1;
            } else if (i == _currentIndex) {
              value = _progressController.value;
            }
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 3,
                    backgroundColor: Colors.white24,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildMedia(StatusEntry item, int index) {
    if (index != _currentIndex) {
      return Center(
        child: Image.network(item.mediaUrl, fit: BoxFit.contain),
      );
    }

    if (item.type == 'video') {
      if (_videoController == null || !_videoController!.value.isInitialized) {
        return const Center(
          child: CircularProgressIndicator(color: Colors.white),
        );
      }
      return Center(
        child: AspectRatio(
          aspectRatio: _videoController!.value.aspectRatio,
          child: VideoPlayer(_videoController!),
        ),
      );
    }

    return Center(
      child: Image.network(
        item.mediaUrl,
        fit: BoxFit.contain,
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return const CircularProgressIndicator(color: Colors.white);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.group.statuses[_currentIndex];

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: _buildProgressBars(),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  CircleAvatar(
                    backgroundImage: widget.group.profileImageUrl.isNotEmpty
                        ? NetworkImage(widget.group.profileImageUrl)
                        : null,
                    child: widget.group.profileImageUrl.isEmpty
                        ? const Icon(Icons.person, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.group.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          _timeAgo(status.createdAt),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (_) => _pauseStory(),
                onPointerUp: (_) => _resumeStory(),
                onPointerCancel: (_) => _resumeStory(),
                child: PageView.builder(
                  controller: _pageController,
                  physics: _isPaused
                      ? const NeverScrollableScrollPhysics()
                      : const PageScrollPhysics(),
                  itemCount: widget.group.statuses.length,
                  onPageChanged: _onPageChanged,
                  itemBuilder: (context, index) =>
                      _buildMedia(widget.group.statuses[index], index),
                ),
              ),
            ),
            if (_isPaused)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Pausado · Suelta para continuar',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
