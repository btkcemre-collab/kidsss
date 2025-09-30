import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';

void main() => runApp(const KidsVideoApp());

class KidsVideoApp extends StatelessWidget {
  const KidsVideoApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Neşeli Minik Videolar',
      theme: ThemeData(primarySwatch: Colors.purple),
      home: const KidsVideoPage(),
    );
  }
}

class KidsVideoPage extends StatefulWidget {
  const KidsVideoPage({super.key});
  @override
  State<KidsVideoPage> createState() => _KidsVideoPageState();
}

class _KidsVideoPageState extends State<KidsVideoPage> {
  final _prompt = TextEditingController(text: "Renkli balonlarla dans eden dinozor");
  bool _loading = false;
  String? _jobId;
  String? _videoUrl;
  Timer? _poller;

  Future<void> _start() async {
    setState(() { _loading = true; _videoUrl = null; });
    try {
      final resp = await http.post(
        Uri.parse('/generate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'prompt': _prompt.text,
          'durationSec': 4,
          'resolution': '720p',
        }),
      );
      if (resp.statusCode != 200) throw Exception('Generate failed: ${resp.body}');
      _jobId = (jsonDecode(resp.body) as Map)['jobId'] as String;
      _poll();
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e')));
    }
  }

  void _poll() {
    _poller?.cancel();
    _poller = Timer.periodic(const Duration(2), (_) async {
      if (_jobId == null) return;
      final resp = await http.get(Uri.parse('/status/$_jobId'));
      if (resp.statusCode != 200) return;
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final status = data['status'] as String;
      if (status == 'succeeded') {
        _poller?.cancel();
        setState(() { _videoUrl = data['videoUrl'] as String; _loading = false; });
      } else if (status == 'failed') {
        _poller?.cancel();
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Üretim başarısız: ${data['error'] ?? 'bilinmiyor'}')),
        );
      }
    });
  }

  @override
  void dispose() { _poller?.cancel(); _prompt.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Neşeli Minik Videolar")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(
            controller: _prompt,
            maxLength: 140,
            decoration: const InputDecoration(
              labelText: "Ne görmek istiyorsun?",
              helperText: "Örn: Renkli balonlarla dans eden dinozor",
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _loading ? null : _start,
            child: _loading ? const CircularProgressIndicator() : const Text("Oluştur"),
          ),
          const SizedBox(height: 16),
          if (_videoUrl != null) Expanded(child: _Player(url: _videoUrl!)),
        ]),
      ),
    );
  }
}

class _Player extends StatefulWidget {
  final String url;
  const _Player({required this.url});
  @override
  State<_Player> createState() => _PlayerState();
}

class _PlayerState extends State<_Player> {
  late final VideoPlayerController _vc;
  ChewieController? _chewie;

  @override
  void initState() {
    super.initState();
    _vc = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) {
        setState(() {
          _chewie = ChewieController(
            videoPlayerController: _vc,
            autoPlay: true,
            looping: true,
          );
        });
      });
  }

  @override
  void dispose() { _vc.dispose(); _chewie?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (!_vc.value.isInitialized || _chewie == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Chewie(controller: _chewie!);
  }
}
