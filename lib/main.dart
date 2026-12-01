import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  runApp(const AlphaMovieRecapApp());
}

class AlphaMovieRecapApp extends StatelessWidget {
  const AlphaMovieRecapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ALPHA MOVIE RECAP AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C5CFC),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF10111A),
        useMaterial3: true,
      ),
      home: const RecapHomePage(),
    );
  }
}

class RecapHomePage extends StatefulWidget {
  const RecapHomePage({super.key});

  @override
  State<RecapHomePage> createState() => _RecapHomePageState();
}

class _RecapHomePageState extends State<RecapHomePage> {
  final _serverController = TextEditingController();
  final _videoController = TextEditingController();
  String _duration = '5';
  bool _busy = false;
  String? _message;
  String? _savedPath;

  @override
  void dispose() {
    _serverController.dispose();
    _videoController.dispose();
    super.dispose();
  }

  Future<void> _createRecap() async {
    final server = _serverController.text.trim().replaceFirst(RegExp(r'/+$'), '');
    final videoUrl = _videoController.text.trim();

    if (server.isEmpty || !(server.startsWith('https://') || server.startsWith('http://'))) {
      setState(() => _message = 'Masukkan alamat server backend yang valid.');
      return;
    }
    if (videoUrl.isEmpty || !(videoUrl.startsWith('https://') || videoUrl.startsWith('http://'))) {
      setState(() => _message = 'Masukkan link film/video yang valid.');
      return;
    }

    setState(() {
      _busy = true;
      _message = 'Mengirim link video ke server AI...';
      _savedPath = null;
    });

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 30);
    try {
      final request = await client.postUrl(Uri.parse('$server/api/recap/from-url'));
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode({
        'video_url': videoUrl,
        'duration_minutes': int.parse(_duration),
      }));

      final response = await request.close().timeout(const Duration(minutes: 60));
      final bytes = await response.fold<List<int>>(
        <int>[],
        (all, chunk) => all..addAll(chunk),
      ).timeout(const Duration(minutes: 60));

      if (response.statusCode != HttpStatus.ok) {
        var detail = 'Server gagal memproses video (HTTP ${response.statusCode}).';
        try {
          final body = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
          detail = (body['detail'] ?? detail).toString();
        } catch (_) {}
        throw Exception(detail);
      }

      if (bytes.length < 1024) {
        throw Exception('File MP4 yang diterima tidak valid.');
      }

      final directory = await getApplicationDocumentsDirectory();
      final outputDirectory = Directory('${directory.path}/ALPHA_MOVIE_RECAP');
      await outputDirectory.create(recursive: true);
      final output = File(
        '${outputDirectory.path}/recap_${DateTime.now().millisecondsSinceEpoch}.mp4',
      );
      await output.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      setState(() {
        _savedPath = output.path;
        _message = 'Recap selesai. File MP4 tersimpan di aplikasi.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _message = 'Gagal: ${error.toString().replaceFirst('Exception: ', '')}');
    } finally {
      client.close(force: true);
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ALPHA MOVIE RECAP AI'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Icon(Icons.movie_creation_outlined, size: 72, color: Color(0xFF9B83FF)),
            const SizedBox(height: 12),
            Text(
              'Ubah film menjadi video recap',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Masukkan link video yang boleh kamu akses dan olah. AI akan memilih adegan penting dari video asli dan menyusunnya menjadi MP4.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            TextField(
              controller: _serverController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Alamat server AI',
                hintText: 'https://alamat-server-kamu',
                prefixIcon: Icon(Icons.dns_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _videoController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Link film/video',
                hintText: 'https://...',
                prefixIcon: Icon(Icons.link),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _duration,
              decoration: const InputDecoration(
                labelText: 'Durasi recap',
                prefixIcon: Icon(Icons.timer_outlined),
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: '1', child: Text('1 menit')),
                DropdownMenuItem(value: '3', child: Text('3 menit')),
                DropdownMenuItem(value: '5', child: Text('5 menit')),
                DropdownMenuItem(value: '10', child: Text('10 menit')),
              ],
              onChanged: _busy ? null : (value) {
                if (value != null) setState(() => _duration = value);
              },
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _busy ? null : _createRecap,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.movie_filter_outlined),
              label: Text(_busy ? 'Memproses video...' : 'BUAT MOVIE RECAP'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
              ),
            ),
            if (_message != null) ...[
              const SizedBox(height: 20),
              Text(_message!, textAlign: TextAlign.center),
            ],
            if (_savedPath != null) ...[
              const SizedBox(height: 8),
              SelectableText(_savedPath!, textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }
}
