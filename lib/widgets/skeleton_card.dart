import 'package:material_ui/material_ui.dart';

// Skeleton loading: kerangka abu-abu berbentuk kartu asli yang "berdenyut"
// (redup ↔ terang) selama data pertama dimuat. Pengguna langsung melihat
// bentuk halaman yang akan muncul, jadi terasa lebih cepat daripada spinner.
// Hanya widget bawaan Flutter (tanpa package shimmer).

/// Animasi denyut untuk skeleton: opacity anaknya bolak-balik 0.4 ↔ 1.0.
///
/// Ini animasi EKSPLISIT: kita sendiri yang memegang [AnimationController]
/// (mulai, ulang, berhenti). Beda dengan animasi IMPLISIT
/// (AnimatedContainer/AnimatedOpacity) yang hanya beranimasi sekali saat
/// nilainya berubah — animasi implisit tidak bisa berulang terus sendiri.
///
/// Efisiensi: cukup SATU [SkeletonPulse] membungkus seluruh grid/list
/// skeleton → satu controller & satu ticker untuk semua kartu, bukan satu
/// per kartu. Semua kartu juga berdenyut serempak.
class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({super.key, required this.child});

  final Widget child;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

// SingleTickerProviderStateMixin: State ini menjadi "vsync" — penyedia
// Ticker yang berdetak sekali per frame layar. Ticker otomatis berhenti
// saat widget tidak terlihat (mis. tab lain), jadi hemat baterai.
class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    // Controller bergerak 0 → 1 selama 900 ms, lalu repeat(reverse: true):
    // 1 → 0, 0 → 1, ... terus sampai dispose.
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    // Tween memetakan 0..1 menjadi opacity 0.4..1.0 (tidak pernah hilang
    // total). CurvedAnimation easeInOut: melambat di ujung → denyut halus.
    _opacity = Tween<double>(
      begin: 0.4,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    // Hentikan ticker DULU sebelum State dibuang. Tanpa ini muncul error
    // "A Ticker was active" dan animasi bocor (terus berjalan).
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // FadeTransition hanya mengubah lapisan opacity setiap frame; anak-anak
    // (kartu skeleton) TIDAK dibangun ulang → murah.
    return FadeTransition(opacity: _opacity, child: widget.child);
  }
}

/// Pembungkus skeleton: label untuk pembaca layar + satu [SkeletonPulse].
/// Bentuk-bentuk abu-abu di dalamnya disembunyikan dari TalkBack
/// (ExcludeSemantics) karena hanya hiasan.
class SkeletonLoading extends StatelessWidget {
  const SkeletonLoading({
    super.key,
    required this.child,
    this.label = 'Memuat data...',
  });

  final Widget child;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      liveRegion: true, // TalkBack membacakan saat skeleton muncul
      child: ExcludeSemantics(child: SkeletonPulse(child: child)),
    );
  }
}

/// Satu kotak abu-abu (blok foto atau batang teks).
class _Bone extends StatelessWidget {
  const _Bone({this.width, this.height, this.radius = 4});

  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        // surfaceContainerHighest: abu-abu yang cocok di tema terang & gelap.
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Batang teks selebar [widthFactor] dari ruang yang tersedia.
class _Bar extends StatelessWidget {
  const _Bar({required this.widthFactor, required this.height});

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: AlignmentDirectional.centerStart,
      child: _Bone(height: height),
    );
  }
}

/// Kerangka [DriverCard] (mode grid): garis kiri, blok foto, 2 batang teks.
class SkeletonDriverCard extends StatelessWidget {
  const SkeletonDriverCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias, // sudut membulat sama dengan kartu asli
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Garis tim di kiri (abu-abu karena tim belum diketahui).
          Container(width: 5, color: colorScheme.outlineVariant),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Blok foto mengisi sisa tinggi, seperti _buildPhoto.
                const Expanded(child: _Bone(radius: 0)),
                const Padding(
                  padding: EdgeInsets.fromLTRB(10, 10, 10, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Bar(widthFactor: 0.7, height: 10), // nama tim
                      SizedBox(height: 8),
                      _Bar(widthFactor: 0.45, height: 14), // poin
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kerangka [DriverListTile] (mode list): lencana, foto kecil, 3 batang.
class SkeletonListTile extends StatelessWidget {
  const SkeletonListTile({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: colorScheme.outlineVariant, width: 5),
          ),
        ),
        // Padding sama dengan DriverListTile (kanan 56 = ruang tombol hati).
        padding: const EdgeInsets.fromLTRB(8, 8, 56, 8),
        child: const Row(
          children: [
            _Bone(width: 36, height: 24, radius: 8), // lencana posisi
            SizedBox(width: 10),
            _Bone(width: 52, height: 52, radius: 8), // foto kecil
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Bar(widthFactor: 0.75, height: 14), // nama
                  SizedBox(height: 6),
                  _Bar(widthFactor: 0.5, height: 10), // tim
                  SizedBox(height: 6),
                  _Bar(widthFactor: 0.35, height: 12), // poin
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kerangka [CircuitCard]: blok peta 120x90 di kiri, 2 batang di kanan.
class SkeletonCircuitCard extends StatelessWidget {
  const SkeletonCircuitCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          children: [
            _Bone(width: 120, height: 90, radius: 8), // peta sirkuit
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Bar(widthFactor: 0.8, height: 16), // nama sirkuit
                  SizedBox(height: 10),
                  _Bar(widthFactor: 0.5, height: 12), // lokasi
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
