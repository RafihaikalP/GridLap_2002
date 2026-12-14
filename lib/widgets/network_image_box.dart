import 'package:material_ui/material_ui.dart';

import '../theme/team_colors.dart';

/// Gambar dari internet dengan indikator loading dan cadangan (fallback).
/// Jika URL kosong atau gambar gagal dimuat, tampilkan kotak berwarna
/// berisi [fallbackText] (mis. kode pembalap "ANT").
class NetworkImageBox extends StatelessWidget {
  const NetworkImageBox({
    super.key,
    required this.url,
    required this.fallbackText,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.fallbackColor,
  });

  final String? url;
  final String fallbackText;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  /// Warna latar kotak cadangan (mis. warna tim). null = primaryContainer
  /// seperti sebelumnya, jadi pemanggil lama tidak berubah.
  final Color? fallbackColor;

  @override
  Widget build(BuildContext context) {
    final imageUrl = url;
    Widget child;

    if (imageUrl == null || imageUrl.isEmpty) {
      // Tidak ada URL: langsung tampilkan cadangan, tanpa request jaringan.
      child = _buildFallback(context);
    } else {
      child = Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: fit,
        // Selama gambar diunduh: tampilkan indikator kecil.
        loadingBuilder: (context, imageChild, loadingProgress) {
          if (loadingProgress == null) return imageChild; // sudah selesai
          return SizedBox(
            width: width,
            height: height,
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        },
        // Gagal (404, offline, dll.): tampilkan cadangan.
        errorBuilder: (context, error, stackTrace) => _buildFallback(context),
      );
    }

    if (borderRadius != null) {
      child = ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }

  /// Kotak berwarna dengan teks tebal di tengah.
  Widget _buildFallback(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final background = fallbackColor ?? colorScheme.primaryContainer;
    // Warna kustom: teks hitam/putih menurut luminans latar.
    final foreground = fallbackColor != null
        ? onTeamColor(fallbackColor!)
        : colorScheme.onPrimaryContainer;
    return Container(
      width: width,
      height: height,
      color: background,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          fallbackText,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: foreground,
          ),
        ),
      ),
    );
  }
}
