import 'dart:async';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

void main() => runApp(VideoPlayerApp());

class VideoPlayerApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GeeksForGeeks',
      home: VideoPlayerScreen(),
    );
  }
}

class VideoPlayerScreen extends StatefulWidget {
  VideoPlayerScreen({Key? key}) : super(key: key);

  @override
  _VideoPlayerScreenState createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late VideoPlayerController _controller = VideoPlayerController.network(
    'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
  );late Future<void> _initializeVideoPlayerFuture = _controller.initialize();

  // MOD: Added playback state to track position, duration, and buffering
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  bool _isBuffering = false;
  VoidCallback? _controllerListener;

  @override
  void initState() {
    super.initState();
    _controller.setLooping(true);

    // MOD: Added controller listener to keep UI in sync with playback state
    _controllerListener = () {
      if (!mounted) return;
      final value = _controller.value;
      if (value.isInitialized) {
        setState(() {
          _currentPosition = value.position;
          _totalDuration = value.duration;
          _isBuffering = value.isBuffering;
        });
      }
    };
    _controller.addListener(_controllerListener!);
  }

  @override
  void dispose() {
    // MOD: Remove listener before disposing controller
    if (_controllerListener != null) {
      _controller.removeListener(_controllerListener!);
    }
    _controller.dispose();
    super.dispose();
  }

  // MOD: Helper to seek forward/backward with clamping
  void _seekBy(Duration offset) {
    if (!_controller.value.isInitialized) return;
    final now = _controller.value.position;
    final total = _controller.value.duration;
    Duration target = now + offset;
    if (target < Duration.zero) target = Duration.zero;
    if (target > total) target = total;
    _controller.seekTo(target);
  }
  // MOD: Helper to format elapsed/total time for UI
  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);
    if (hours > 0) {
      return '$hours:${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
    return '${twoDigits(minutes)}:${twoDigits(seconds)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('GeeksForGeeks'),
        foregroundColor: Colors.white,
        backgroundColor: Colors.green,
      ),
      body: FutureBuilder(
        future: _initializeVideoPlayerFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            // MOD: Replaced simple video-only UI with video + custom controls
            return Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: _controller.value.aspectRatio,
                  child: VideoPlayer(_controller),
                ),
                const SizedBox(height: 16),
                // MOD: Controls row (seek backward, play/pause, seek forward)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.replay_10),
                      onPressed: _controller.value.isInitialized
                          ? () => _seekBy(const Duration(seconds: -10))
                          : null,
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _controller.value.isInitialized
                          ? () {
                              setState(() {
                                if (_controller.value.isPlaying) {
                                  _controller.pause();
                                } else {
                                  _controller.play();
                                }
                              });
                            }
                          : null,
                      child: Icon(
                        _controller.value.isPlaying
                            ? Icons.pause
                            : Icons.play_arrow,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.forward_10),
                      onPressed: _controller.value.isInitialized
                          ? () => _seekBy(const Duration(seconds: 10))
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // MOD: Position slider with scrubbing
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Slider(
                    min: 0,
                    max: (_totalDuration.inMilliseconds <= 0
                            ? 1
                            : _totalDuration.inMilliseconds)
                        .toDouble(),
                    value: _currentPosition.inMilliseconds
                        .clamp(0, _totalDuration.inMilliseconds)
                        .toDouble(),
                    onChanged: _controller.value.isInitialized
                        ? (value) {
                            setState(() {
                              _currentPosition =
                                  Duration(milliseconds: value.toInt());
                            });
                          }
                        : null,
                    onChangeEnd: _controller.value.isInitialized
                        ? (value) {
                            _controller.seekTo(
                                Duration(milliseconds: value.toInt()));
                          }
                        : null,
                  ),
                ),
                // MOD: Time labels (elapsed/total) and simple status text
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_formatDuration(_currentPosition)} / ${_formatDuration(_totalDuration)}',
                      ),
                      Text(
                        _controller.value.isPlaying
                            ? 'Playing'
                            : (_isBuffering ? 'Buffering' : 'Paused'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            );
          } else if (snapshot.hasError) {
            return Center(
              child: Text('Error loading video: ${snapshot.error}'),
            );
          } else {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading video...'),
                ],
              ),
            );
          }
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          setState(() {
            if (_controller.value.isPlaying) {
              _controller.pause();
            } else {
              _controller.play();
            }
          });
        },
        child: Icon(
          _controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
        ),
      ),
    );
  }
}