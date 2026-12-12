import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/note.dart';
import '../providers/note_provider.dart';

/// Bagian "Catatan saya" di halaman detail pembalap (W5: tambah, tampil, hapus).
///
/// Semua akses data lewat NoteProvider (bukan DatabaseService langsung):
/// - context.watch → daftar catatan & loading.
/// - context.read  → addNote / deleteNote / loadNotes.
class NoteSection extends StatefulWidget {
  const NoteSection({super.key, required this.driverId});

  final String driverId;

  @override
  State<NoteSection> createState() => _NoteSectionState();
}

class _NoteSectionState extends State<NoteSection> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Dijalankan setelah frame pertama: loadNotes memanggil notifyListeners,
    // yang tidak boleh terjadi saat widget tree sedang dibangun.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<NoteProvider>().loadNotes(widget.driverId),
    );
  }

  @override
  void dispose() {
    _controller.dispose(); // controller wajib dibuang agar tidak bocor memori
    super.dispose();
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    final bool ok;
    try {
      ok = await context.read<NoteProvider>().addNote(
            widget.driverId,
            _controller.text,
          );
    } catch (_) {
      if (!mounted) return;
      _showSnackBar(context, 'Gagal menyimpan catatan');
      return;
    }
    // Setelah await, widget bisa saja sudah ditutup (pengguna menekan kembali).
    if (!mounted) return;

    if (!ok) {
      _showSnackBar(context, 'Catatan tidak boleh kosong');
      return;
    }
    _controller.clear();
    FocusScope.of(context).unfocus(); // tutup keyboard
    _showSnackBar(context, 'Catatan disimpan');
  }

  Future<void> _confirmDelete(Note note) async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: Text(
          note.content,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: colorScheme.error),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await context.read<NoteProvider>().deleteNote(note);
    if (!mounted) return;
    _showSnackBar(context, 'Catatan dihapus');
  }

  /// "2026-12-12T09:05:00.000" → "12/12/2026 09:05". Tanpa package intl.
  String _formatDateTime(String iso) {
    final date = DateTime.tryParse(iso);
    if (date == null) return '-';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year} '
        '${two(date.hour)}:${two(date.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final p = context.watch<NoteProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Catatan saya', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        TextField(
          controller: _controller,
          minLines: 1,
          maxLines: 3,
          textInputAction: TextInputAction.newline,
          keyboardType: TextInputType.multiline,
          decoration: const InputDecoration(
            labelText: 'Catatan baru',
            hintText: 'Tulis catatan tentang pembalap ini...',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: _save,
          icon: const Icon(Icons.save),
          label: const Text('Simpan'),
        ),
        const SizedBox(height: 16),
        if (p.isLoading && p.notes.isEmpty)
          const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else if (p.notes.isEmpty)
          Text(
            'Belum ada catatan.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          )
        else ...[
          Text(
            'Tekan lama catatan untuk menghapus',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          // Halaman detail sudah memakai ListView. Daftar catatan cukup
          // di-spread ke Column (bukan ListView kedua) supaya tidak ada
          // scroll di dalam scroll; jumlah catatan per pembalap kecil.
          ...p.notes.map(
            (note) => Card(
              child: Semantics(
                onLongPressHint: 'hapus catatan',
                child: ListTile(
                  leading: const Icon(Icons.sticky_note_2_outlined),
                  title: Text(note.content),
                  subtitle: Text(_formatDateTime(note.createdAt)),
                  onLongPress: () => _confirmDelete(note),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
