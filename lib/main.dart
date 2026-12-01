import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const AlphaMovieRecapApp());

class AlphaMovieRecapApp extends StatelessWidget {
  const AlphaMovieRecapApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'ALPHA MOVIE RECAP AI',
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF090B14),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF8B5CF6),
            brightness: Brightness.dark,
            surface: const Color(0xFF151827),
          ),
          useMaterial3: true,
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFF151827),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFF292E42)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFF9B7BFF)),
            ),
          ),
        ),
        home: const HomePage(),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _title = TextEditingController();
  final _notes = TextEditingController();
  final _server = TextEditingController();
  String _duration = '5 menit';
  String? _script;
  String? _error;
  bool _busy = false;
  bool _serverReady = false;

  @override
  void initState() {
    super.initState();
    _loadServer();
  }

  Future<void> _loadServer() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString('api_base_url') ?? '';
    if (!mounted) return;
    _server.text = value;
    setState(() => _serverReady = value.isNotEmpty);
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _server.dispose();
    super.dispose();
  }

  Future<void> _saveServer() async {
    final prefs = await SharedPreferences.getInstance();
    final value = _server.text.trim().replaceFirst(RegExp(r'/+$'), '');
    await prefs.setString('api_base_url', value);
    if (!mounted) return;
    setState(() => _serverReady = value.isNotEmpty);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Alamat server disimpan di perangkat.')),
    );
  }

  Future<void> _configureServer() async {
    _server.text = (await SharedPreferences.getInstance())
        .getString('api_base_url') ?? '';
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Koneksi AI'),
        content: TextField(
          controller: _server,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'URL server API',
            hintText: 'https://alamat-server.onrender.com',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: _saveServer,
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _createRecap() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Masukkan judul film terlebih dahulu.');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final base = (prefs.getString('api_base_url') ?? '')
        .replaceFirst(RegExp(r'/+$'), '');
    if (base.isEmpty) {
      setState(() => _error =
          'Server AI belum diatur. Buka ikon pengaturan untuk memasukkan URL server.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _script = null;
    });
    try {
      final response = await http
          .post(
            Uri.parse('$base/api/recap'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'title': title,
              'notes': _notes.text.trim(),
              'duration': _duration,
              'language': 'Bahasa Indonesia',
            }),
          )
          .timeout(const Duration(seconds: 100));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(data['detail'] ?? 'Server AI mengalami kesalahan.');
      }
      if (!mounted) return;
      setState(() => _script = data['script'] as String? ?? '');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('ALPHA MOVIE RECAP AI',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800,
                  letterSpacing: 1.1)),
          actions: [
            IconButton(
              tooltip: 'Pengaturan server AI',
              onPressed: _configureServer,
              icon: Icon(Icons.settings,
                  color: _serverReady ? Colors.greenAccent : null),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF30205F), Color(0xFF151827)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: const Color(0xFF514080)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.movie_creation_outlined, size: 34,
                        color: Color(0xFFC4B5FD)),
                    SizedBox(height: 18),
                    Text('CERITAKAN FILM DENGAN CARA BARU',
                        style: TextStyle(fontSize: 22,
                            fontWeight: FontWeight.w900, height: 1.15)),
                    SizedBox(height: 8),
                    Text(
                      'Buat naskah recap berbahasa Indonesia dengan bantuan AI.',
                      style: TextStyle(color: Color(0xFFC6C8D3), height: 1.45),
                    ),
                    SizedBox(height: 16),
                    Row(children: [
                      _FeatureChip(icon: Icons.auto_awesome, label: 'Gemini AI'),
                      SizedBox(width: 8),
                      _FeatureChip(icon: Icons.movie_filter, label: 'Movie studio'),
                    ]),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              const _SectionTitle(number: '01', title: 'SUMBER CERITA'),
              const SizedBox(height: 12),
              TextField(
                controller: _title,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Judul film',
                  hintText: 'Masukkan judul film',
                  prefixIcon: Icon(Icons.movie_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notes,
                minLines: 4,
                maxLines: 7,
                decoration: const InputDecoration(
                  labelText: 'Sinopsis, catatan, atau alur cerita',
                  hintText: 'Masukkan ringkasan atau informasi cerita yang kamu miliki...',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Gunakan sinopsis atau materi yang boleh kamu gunakan. '
                'Aplikasi tidak mengambil atau mengunduh film dari situs lain.',
                style: TextStyle(color: Color(0xFF9298AE), fontSize: 12),
              ),
              const SizedBox(height: 24),
              const _SectionTitle(number: '02', title: 'PENGATURAN VIDEO'),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _duration,
                decoration: const InputDecoration(
                  labelText: 'Durasi target',
                  prefixIcon: Icon(Icons.timer_outlined),
                ),
                items: ['1 menit', '3 menit', '5 menit', '10 menit']
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _duration = v);
                },
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _busy ? null : _createRecap,
                icon: _busy
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.auto_awesome),
                label: Text(_busy ? 'AI SEDANG MENULIS...' : 'BUAT NASKAH DENGAN AI'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: const Color(0xFF7654DB),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3A2029),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(_error!,
                      style: const TextStyle(color: Color(0xFFFFB9B9))),
                ),
              ],
              if (_script != null) ...[
                const SizedBox(height: 26),
                const _SectionTitle(number: '03', title: 'NASKAH RECAP AI'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF151827),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF343A52)),
                  ),
                  child: SelectableText(_script!,
                      style: const TextStyle(height: 1.6, fontSize: 13)),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text(
                          'Pilih dan salin teks naskah di atas.')),
                    );
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('Naskah dapat dipilih dan disalin'),
                ),
              ],
              const SizedBox(height: 28),
              const Divider(color: Color(0xFF292E42)),
              const Text('TAHAP PENGEMBANGAN',
                  style: TextStyle(fontWeight: FontWeight.w800,
                      letterSpacing: 1)),
              const SizedBox(height: 10),
              const _RoadmapItem(icon: Icons.edit_note,
                  title: 'AI Script Generator',
                  subtitle: 'Naskah recap melalui Gemini API.', done: true),
              const _RoadmapItem(icon: Icons.image_outlined,
                  title: 'Original Visual Generator',
                  subtitle: 'Ilustrasi dan adegan visual orisinal.', done: false),
              const _RoadmapItem(icon: Icons.record_voice_over_outlined,
                  title: 'AI Voice & Video Renderer',
                  subtitle: 'Narasi suara dan ekspor video MP4.', done: false),
            ],
          ),
        ),
      );
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: const Color(0xFFD6CCFF)),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 11,
              fontWeight: FontWeight.w600)),
        ]),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.number, required this.title});
  final String number;
  final String title;
  @override
  Widget build(BuildContext context) => Row(children: [
        Text(number, style: const TextStyle(color: Color(0xFFB49AFF),
            fontWeight: FontWeight.w900)),
        const SizedBox(width: 10),
        Text(title, style: const TextStyle(fontSize: 14,
            fontWeight: FontWeight.w800, letterSpacing: .6)),
      ]);
}

class _RoadmapItem extends StatelessWidget {
  const _RoadmapItem({required this.icon, required this.title,
    required this.subtitle, required this.done});
  final IconData icon;
  final String title;
  final String subtitle;
  final bool done;
  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF25213D),
          child: Icon(icon, color: const Color(0xFFC4B5FD), size: 20),
        ),
        title: Text(title, style: const TextStyle(fontSize: 13,
            fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11,
            color: Color(0xFF9298AE))),
        trailing: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
            color: done ? Colors.greenAccent : const Color(0xFF737990),
            size: 19),
      );
}
