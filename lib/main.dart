import 'package:flutter/material.dart';

void main() {
  runApp(const AlphaMovieRecapApp());
}

class AlphaMovieRecapApp extends StatelessWidget {
  const AlphaMovieRecapApp({super.key});

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF090B14);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ALPHA MOVIE RECAP AI',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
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
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  String _duration = '5 menit';
  bool _busy = false;
  String? _script;

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _createDraft() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan judul film terlebih dahulu.')),
      );
      return;
    }
    setState(() {
      _busy = true;
      _script = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    final notes = _notesController.text.trim();
    setState(() {
      _busy = false;
      _script = 'DRAF STORYBOARD — $title\n\n'
          'PEMBUKA\n'
          'Perkenalkan dunia cerita $title dengan narasi singkat yang '
          'membangun rasa penasaran penonton.\n\n'
          'BAGIAN 1 — AWAL CERITA\n'
          'Jelaskan latar, tokoh utama, dan situasi yang memulai konflik. '
          'Gunakan ringkasan dengan kata-kata sendiri.\n\n'
          'BAGIAN 2 — KONFLIK\n'
          'Uraikan tantangan terbesar tokoh dan keputusan penting yang '
          'mengubah arah cerita.\n\n'
          'BAGIAN 3 — PUNCAK CERITA\n'
          'Bangun ketegangan menuju momen paling menentukan tanpa '
          'menyalin dialog atau adegan film.\n\n'
          'PENUTUP\n'
          'Akhiri dengan kesimpulan dan pertanyaan untuk mengajak '
          'penonton berdiskusi.\n\n'
          'Durasi target: $_duration\n'
          'Catatan pengguna: ${notes.isEmpty ? 'Belum ada' : notes}\n\n'
          'CATATAN: Ini contoh kerangka lokal, belum dihasilkan oleh AI. '
          'Hubungkan penyedia AI untuk membuat naskah lengkap.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ALPHA MOVIE RECAP AI',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800,
              letterSpacing: 1.1),
        ),
        actions: [
          IconButton(
            tooltip: 'Informasi',
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'ALPHA MOVIE RECAP AI',
              applicationVersion: '0.1.0',
              children: const [
                Text('Fondasi aplikasi pembuat naskah dan video recap film.'),
                SizedBox(height: 8),
                Text('Fitur AI dan render video akan dihubungkan pada tahap berikutnya.'),
              ],
            ),
            icon: const Icon(Icons.info_outline),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.movie_creation_outlined,
                      size: 34, color: Color(0xFFC4B5FD)),
                  const SizedBox(height: 18),
                  const Text('UBAH IDE MENJADI CERITA',
                      style: TextStyle(fontSize: 22,
                          fontWeight: FontWeight.w900, height: 1.15)),
                  const SizedBox(height: 8),
                  Text(
                    'Rancang naskah recap film dengan alur yang menarik '
                    'dan konsep visual orisinal.',
                    style: TextStyle(color: Colors.white.withValues(alpha: .76),
                        height: 1.45),
                  ),
                  const SizedBox(height: 18),
                  const Row(
                    children: [
                      _FeatureChip(icon: Icons.auto_awesome, label: 'AI-ready'),
                      SizedBox(width: 8),
                      _FeatureChip(icon: Icons.video_library_outlined,
                          label: 'Video studio'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            const _SectionTitle(number: '01', title: 'SUMBER CERITA'),
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Judul film',
                hintText: 'Contoh: The Lost World',
                prefixIcon: Icon(Icons.movie_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Catatan atau ringkasan cerita (opsional)',
                hintText: 'Tuliskan informasi cerita yang ingin dirangkum...',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.notes),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Tautan film dapat ditambahkan pada integrasi berikutnya. '
              'Aplikasi tidak mengunduh film dari tautan.',
              style: TextStyle(color: Color(0xFF9298AE), fontSize: 12),
            ),
            const SizedBox(height: 26),
            const _SectionTitle(number: '02', title: 'PENGATURAN VIDEO'),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _duration,
              decoration: const InputDecoration(
                labelText: 'Durasi target',
                prefixIcon: Icon(Icons.timer_outlined),
              ),
              items: const ['1 menit', '3 menit', '5 menit', '10 menit']
                  .map((value) => DropdownMenuItem(
                      value: value, child: Text(value)))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _duration = value);
              },
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _busy ? null : _createDraft,
              icon: _busy
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.auto_awesome),
              label: Text(_busy ? 'Menyiapkan...' : 'BUAT DRAF RECAP'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                backgroundColor: const Color(0xFF7654DB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15)),
              ),
            ),
            if (_script != null) ...[
              const SizedBox(height: 26),
              const _SectionTitle(number: '03', title: 'DRAF STORYBOARD'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF151827),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF343A52)),
                ),
                child: SelectableText(
                  _script!,
                  style: const TextStyle(height: 1.55, fontSize: 13),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Mode demo: draf ini adalah kerangka contoh lokal, bukan '
                'hasil AI dan belum menjadi video.',
                style: TextStyle(color: Color(0xFFF0C674), fontSize: 12),
              ),
            ],
            const SizedBox(height: 28),
            const Divider(color: Color(0xFF292E42)),
            const SizedBox(height: 12),
            const Text(
              'LANGKAH SELANJUTNYA',
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1),
            ),
            const SizedBox(height: 12),
            const _RoadmapItem(
              icon: Icons.edit_note,
              title: 'AI Script Generator',
              subtitle: 'Menghasilkan naskah recap yang orisinal.',
              done: false,
            ),
            const _RoadmapItem(
              icon: Icons.image_outlined,
              title: 'Original Visual Generator',
              subtitle: 'Membuat ilustrasi dan adegan visual baru.',
              done: false,
            ),
            const _RoadmapItem(
              icon: Icons.record_voice_over_outlined,
              title: 'AI Voice & Video Renderer',
              subtitle: 'Narasi suara dan ekspor video MP4.',
              done: false,
            ),
          ],
        ),
      ),
    );
  }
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
  const _RoadmapItem({
    required this.icon, required this.title,
    required this.subtitle, required this.done,
  });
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
    trailing: Icon(
      done ? Icons.check_circle : Icons.radio_button_unchecked,
      color: done ? Colors.greenAccent : const Color(0xFF737990),
      size: 19,
    ),
  );
}
