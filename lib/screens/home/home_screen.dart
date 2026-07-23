import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/alat_provider.dart';
import '../../providers/history_provider.dart';
import '../../models/alat_model.dart';
import '../input_log/input_log_screen.dart';
import '../input_log/scan_barcode_screen.dart';
import '../history/history_screen.dart';
import '../../providers/notifikasi_provider.dart';
import '../../providers/kerusakan_provider.dart';
import '../kerusakan/kerusakan_screen.dart';
import '../widgets/loading_shimer.dart';

// ─── WARNA GLOBAL ─────────────────────────────────────────────────────────────

const _kBlue       = Color(0xFF1A3BB3);
const _kBlueDark   = Color(0xFF142D8A);
const _kBlueMid    = Color(0xFF2251CC);
const _kBlueLight  = Color(0xFF3D6BDF);
const _kGreen      = Color(0xFF22C55E);
const _kOrange     = Color(0xFFF59E0B);
const _kRed        = Color(0xFFEF4444);
const _kBg         = Color(0xFFF0F3FA);
const _kText       = Color(0xFF1A1A2E);
const _kSub        = Color(0xFF64748B);
const _kCard       = Colors.white;

// ─── MAIN SHELL ───────────────────────────────────────────────────────────────

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  static const int _scanIndex = 2;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AlatProvider>().fetchAlat();
      context.read<HistoryProvider>().fetchRiwayatTerbaru();
      context.read<KerusakanProvider>().fetchKerusakan();

      // ── Setup notifikasi + polling alat baru ──────────────────────────────
      final notifProvider = context.read<NotifikasiProvider>();

      // Callback: dipanggil otomatis saat ada alat baru yang belum pernah dilihat
      notifProvider.onAlatBaru = (notif) {
        if (!mounted) return;

        // Refresh daftar alat supaya alat baru langsung tampil di home
        context.read<AlatProvider>().fetchAlat();

        // SnackBar floating di atas bottom navbar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 80),
            duration: const Duration(seconds: 4),
            backgroundColor: const Color(0xFF0EA5E9),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            content: Row(
              children: [
                const Icon(
                  Icons.add_box_rounded,
                  color: Colors.white,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Alat Baru Ditambahkan!',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        notif.pesan,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white70,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            action: SnackBarAction(
              label: 'Lihat',
              textColor: Colors.white,
              onPressed: () {
                // Buka halaman notifikasi
                Navigator.pushNamed(context, '/notifikasi');
              },
            ),
          ),
        );
      };

      // Fetch pertama kali, lalu polling tiap 60 detik
      notifProvider.fetchNotifikasi();
      notifProvider.startPolling(intervalSeconds: 60);
    });
  }

  @override
  void dispose() {
    // Hentikan polling saat HomeScreen di-dispose (misal setelah logout)
    context.read<NotifikasiProvider>().stopPolling();
    super.dispose();
  }

  AlatModel? _scannedAlat;

  void _onNavTap(int index) {
    if (index == _scanIndex) {
      _openScan();
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _selectedIndex = index;
      // Reset scanned alat saat berpindah tab manual
      if (index != 1) _scannedAlat = null;
    });
  }

  Future<void> _openScan() async {
    HapticFeedback.mediumImpact();
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const ScanBarcodeScreen()),
    );
    if (result == null || !mounted) return;

    // Cari AlatModel yang sesuai dari provider
    final provider = context.read<AlatProvider>();
    final idAlat = result['id_alat'];
    AlatModel? matched;
    try {
      matched = provider.semuaAlat.firstWhere((a) => a.idAlat == idAlat);
    } catch (_) {}

    setState(() {
      _scannedAlat = matched;
      _selectedIndex = 1; // Pindah ke tab Input Log
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _selectedIndex == 0
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: _kBg,
        body: IndexedStack(
          index: _selectedIndex > _scanIndex
              ? _selectedIndex - 1
              : _selectedIndex,
          children: [
            _HomeBody(onNavigate: _onNavTap),
            InputLogScreen(
                key: ValueKey(_scannedAlat?.idAlat),
                onBack: () => setState(() {
                  _selectedIndex = 0;
                  _scannedAlat = null;
                }),
                initialAlat: _scannedAlat),
            const KerusakanScreen(),
            _ProfileBody(onLogout: _doLogout),
          ],
        ),
        bottomNavigationBar: _BottomNav(
          selectedIndex: _selectedIndex,
          onTap: _onNavTap,
        ),
      ),
    );
  }

  Future<void> _doLogout() async {
    // Pastikan polling berhenti sebelum logout
    context.read<NotifikasiProvider>().stopPolling();
    final auth = context.read<AuthProvider>();
    await auth.logout();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    }
  }
}

// ─── BOTTOM NAVBAR ────────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const _BottomNav({required this.selectedIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: _kBlue.withOpacity(0.10),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                children: [
                  _NavTab(
                      icon: Icons.home_rounded,
                      label: 'Home',
                      index: 0,
                      selected: selectedIndex,
                      onTap: onTap),
                  _NavTab(
                      icon: Icons.edit_note_rounded,
                      label: 'Input',
                      index: 1,
                      selected: selectedIndex,
                      onTap: onTap),
                  const Expanded(child: SizedBox()),
                  _NavTab(
                      icon: Icons.report_problem_rounded,
                      label: 'Kerusakan',
                      index: 3,
                      selected: selectedIndex,
                      onTap: onTap),
                  _NavTab(
                      icon: Icons.person_rounded,
                      label: 'Profil',
                      index: 4,
                      selected: selectedIndex,
                      onTap: onTap),
                ],
              ),
              // Center scan FAB
              Positioned(
                top: -24,
                left: 0,
                right: 0,
                child: Center(
                  child: GestureDetector(
                    onTap: () => onTap(2),
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_kBlueDark, _kBlueMid],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _kBlue.withOpacity(0.50),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 5,
                left: 0,
                right: 0,
                child: Center(
                  child: Text(
                    'Scan',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final int index;
  final int selected;
  final ValueChanged<int> onTap;

  const _NavTab({
    required this.icon,
    required this.label,
    required this.index,
    required this.selected,
    required this.onTap,
  });

  bool get _isSelected => selected == index;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: _isSelected
                    ? _kBlue.withOpacity(0.10)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                icon,
                size: 22,
                color: _isSelected ? _kBlue : Colors.grey.shade400,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight:
                    _isSelected ? FontWeight.w700 : FontWeight.w500,
                color: _isSelected ? _kBlue : Colors.grey.shade400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── HOME BODY ────────────────────────────────────────────────────────────────

class _HomeBody extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  const _HomeBody({required this.onNavigate});

  String _getGreeting() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat Pagi';
    if (h < 15) return 'Selamat Siang';
    if (h < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  String _getGreetingEmoji() {
    final h = DateTime.now().hour;
    if (h < 11) return '☀️';
    if (h < 15) return '🌤️';
    if (h < 18) return '🌅';
    return '🌙';
  }

  String _getKategori(String namaAlat) {
    final n = namaAlat.toUpperCase();
    if (n.contains('X-RAY') || n.contains('XRAY')) return 'X-Ray';
    if (n.contains('WTMD') || n.contains('WALK')) return 'WTMD';
    if (n.contains('HHMD') || n.contains('HANDHELD')) return 'HHMD';
    if (n.contains('ETD')) return 'ETD';
    if (n.contains('BODY SCAN') || n.contains('BODY SCANNER')) return 'Body Scanner';
    if (n.contains('CCTV') || n.contains('KAMERA')) return 'CCTV';
    if (n.contains('ACCESS') || n.contains('KONTROL AKSES')) return 'Access Control';
    if (n.contains('FAS') || n.contains('FIRE')) return 'FAS';
    if (n.contains('PAS') || n.contains('PUBLIC ADDRESS')) return 'PAS';
    if (n.contains('FIDS') || n.contains('FLIGHT INFO')) return 'FIDS';
    if (n.contains('PABX')) return 'PABX';
    if (n.contains('MASTER CLOCK') || n.contains('CLOCK')) return 'Master Clock';
    if (n.contains('BIRD') || n.contains('DETERRENT')) return 'Bird Deterrent';
    if (n.contains('BAS') || n.contains('BUILDING AUTO')) return 'BAS';
    if (n.contains('CONVEYOR') || n.contains('BAGGAGE')) return 'Conveyor';
    if (n.contains('ESCALATOR') || n.contains('ESKALATOR')) return 'Escalator';
    if (n.contains('LIFT') || n.contains('ELEVATOR')) return 'Lift';
    if (n.contains('NETWORK') || n.contains('ETHERNET')) return 'Network';
    if (n.contains('RADIOLINK')) return 'Radiolink';
    return namaAlat.split(' ').first;
  }

  IconData _getIconKategori(String k) {
    switch (k) {
      case 'X-Ray':          return Icons.document_scanner_rounded;
      case 'WTMD':           return Icons.sensors_rounded;
      case 'HHMD':           return Icons.wifi_tethering_rounded;
      case 'ETD':            return Icons.science_rounded;
      case 'Body Scanner':   return Icons.accessibility_new_rounded;
      case 'CCTV':           return Icons.videocam_rounded;
      case 'Access Control': return Icons.lock_rounded;
      case 'FAS':            return Icons.local_fire_department_rounded;
      case 'PAS':            return Icons.campaign_rounded;
      case 'FIDS':           return Icons.flight_rounded;
      case 'PABX':           return Icons.phone_in_talk_rounded;
      case 'Master Clock':   return Icons.access_time_rounded;
      case 'Bird Deterrent': return Icons.speaker_rounded;
      case 'BAS':            return Icons.tune_rounded;
      case 'Conveyor':       return Icons.airline_seat_flat_angled;
      case 'Escalator':      return Icons.escalator;
      case 'Lift':           return Icons.elevator;
      case 'Network':        return Icons.router_rounded;
      case 'Radiolink':      return Icons.cell_tower_rounded;
      default:               return Icons.devices_rounded;
    }
  }

  Color _getKategoriColor(int index) {
    const colors = [
      Color(0xFF1A3BB3),
      Color(0xFF0891B2),
      Color(0xFF059669),
      Color(0xFF7C3AED),
      Color(0xFFDB2777),
      Color(0xFFEA580C),
      Color(0xFF0369A1),
      Color(0xFF065F46),
    ];
    return colors[index % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: _kBlue,
      onRefresh: () async {
        await Future.wait([
          context.read<AlatProvider>().fetchAlat(),
          context.read<HistoryProvider>().fetchRiwayatTerbaru(),
          context.read<NotifikasiProvider>().fetchNotifikasi(),
          context.read<KerusakanProvider>().fetchKerusakan(),
        ]);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // ── HEADER ──
          SliverToBoxAdapter(child: _buildHeader(context)),

          // ── CONTENT ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: 16),
                _buildKerusakanBeratBanner(context),
                _buildLastSyncIndicator(context),
                const SizedBox(height: 4),
                _buildStatusCards(context),
                const SizedBox(height: 20),
                _buildTrenPerforma(context),
                const SizedBox(height: 20),
                _buildQuickActions(context),
                const SizedBox(height: 20),
                _buildPerluPerhatian(context),
                const SizedBox(height: 20),
                _buildKategoriAlat(context),
                const SizedBox(height: 20),
                _buildRiwayatTerbaru(context),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // ── BANNER KERUSAKAN BERAT AKTIF ─────────────────────────────────────────────

  Widget _buildKerusakanBeratBanner(BuildContext context) {
    final kp = context.watch<KerusakanProvider>();
    final beratAktif = kp.kerusakanAktif
        .where((k) => k.kategoriKerusakan.toLowerCase() == 'berat')
        .toList();

    if (beratAktif.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GestureDetector(
        onTap: () => onNavigate(3), // tab Kerusakan
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _kRed.withOpacity(0.10),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kRed.withOpacity(0.25)),
          ),
          child: Row(
            children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  color: _kRed.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.error_rounded,
                    color: _kRed, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${beratAktif.length} Kerusakan Berat Aktif!',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _kRed,
                      ),
                    ),
                    Text(
                      beratAktif.length == 1
                          ? beratAktif.first.namaPeralatan
                          : 'Perlu penanganan segera, ketuk untuk lihat',
                      style: TextStyle(
                        fontSize: 11,
                        color: _kRed.withOpacity(0.80),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: _kRed, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ── LAST SYNC INDICATOR ──────────────────────────────────────────────────────

  Widget _buildLastSyncIndicator(BuildContext context) {
    final ap = context.watch<AlatProvider>();
    final updated = ap.lastUpdated;
    if (updated == null) return const SizedBox.shrink();

    final diff = DateTime.now().difference(updated);
    String label;
    if (diff.inSeconds < 60) {
      label = 'Baru saja diperbarui';
    } else if (diff.inMinutes < 60) {
      label = 'Diperbarui ${diff.inMinutes} menit lalu';
    } else {
      label = 'Diperbarui ${diff.inHours} jam lalu';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Icon(Icons.sync_rounded, size: 12, color: Colors.grey.shade400),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 10.5, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  // ── PERLU PERHATIAN (alat bermasalah) ────────────────────────────────────────

  Widget _buildPerluPerhatian(BuildContext context) {
    final ap = context.watch<AlatProvider>();

    if (ap.isLoading) {
      return Column(
        children: List.generate(
          2,
          (_) => const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: ShimmerBox(height: 64, radius: 16),
          ),
        ),
      );
    }

    final bermasalah = ap.alatBermasalah;
    if (bermasalah.isEmpty) return const SizedBox.shrink();

    final displayed = bermasalah.take(3).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4, height: 18,
                decoration: BoxDecoration(
                  color: _kOrange,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Perlu Perhatian',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _kText,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _kOrange.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${bermasalah.length} alat',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _kOrange.withOpacity(0.90),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...displayed.asMap().entries.map((e) {
            final alat = e.value;
            return Padding(
              padding: EdgeInsets.only(
                  bottom: e.key < displayed.length - 1 ? 8 : 0),
              child: GestureDetector(
                onTap: () => onNavigate(3), // tab Kerusakan
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: alat.statusColor.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34, height: 34,
                        decoration: BoxDecoration(
                          color: alat.statusColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(alat.icon,
                            color: alat.statusColor, size: 17),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              alat.namaAlat,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _kText,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              alat.lokasi.namaLokasi,
                              style: const TextStyle(
                                fontSize: 11,
                                color: _kSub,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: alat.statusColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          alat.statusLabel,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: alat.statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          if (bermasalah.length > 3) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => onNavigate(3),
              child: Center(
                child: Text(
                  'Lihat ${bermasalah.length - 3} lainnya',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _kBlue,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── HEADER ──────────────────────────────────────────────────────────────────

  Widget _buildHeader(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final nama = auth.namaUser ?? 'Teknisi';
    final user = auth.user;
    // Ambil kode bandara dari data akun — fallback ke nama_bandara jika kode tidak ada
    final kodeBandara = (user?['kode_bandara']?.toString().isNotEmpty == true)
        ? user!['kode_bandara'].toString().toUpperCase()
        : (user?['nama_bandara']?.toString().isNotEmpty == true)
            ? user!['nama_bandara'].toString()
            : '-';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Gradient background
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_kBlueDark, _kBlue, _kBlueMid],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              // Dekoratif circles
              Positioned(
                top: -50, right: -50,
                child: Container(
                  width: 200, height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.05),
                  ),
                ),
              ),
              Positioned(
                top: 30, right: 60,
                child: Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.04),
                  ),
                ),
              ),
              Positioned(
                bottom: 30, left: -30,
                child: Container(
                  width: 130, height: 130,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.04),
                  ),
                ),
              ),

              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top row: avatar + notif
                      Row(
                        children: [
                          // Avatar
                          Container(
                            width: 46, height: 46,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withOpacity(0.30),
                                  Colors.white.withOpacity(0.12),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withOpacity(0.50),
                                width: 1.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                (nama.isNotEmpty ? nama[0] : 'U')
                                    .toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      _getGreeting(),
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.80),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _getGreetingEmoji(),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  nama,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Notifikasi bell
                          Consumer<NotifikasiProvider>(
                            builder: (ctx, notifProv, _) => GestureDetector(
                              onTap: () =>
                                  Navigator.pushNamed(ctx, '/notifikasi'),
                              child: Stack(
                                children: [
                                  Container(
                                    width: 44, height: 44,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.15),
                                      borderRadius:
                                          BorderRadius.circular(14),
                                      border: Border.all(
                                        color:
                                            Colors.white.withOpacity(0.25),
                                        width: 1,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.notifications_rounded,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ),
                                  if (notifProv.unreadCount > 0)
                                    Positioned(
                                      right: 6, top: 6,
                                      child: Container(
                                        padding: const EdgeInsets.all(3),
                                        decoration: const BoxDecoration(
                                          color: _kRed,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          notifProv.unreadCount > 9
                                              ? '9+'
                                              : '${notifProv.unreadCount}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 8,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // Tanggal + bandara info
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.20),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              color: Colors.white.withOpacity(0.80),
                              size: 14,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              DateFormat('EEEE, d MMMM yyyy', 'id_ID')
                                  .format(DateTime.now()),
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.90),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              width: 1,
                              height: 14,
                              color: Colors.white.withOpacity(0.25),
                            ),
                            const SizedBox(width: 10),
                            Icon(
                              Icons.flight_takeoff_rounded,
                              color: Colors.white.withOpacity(0.80),
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              kodeBandara,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.90),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Curved bottom edge
        Positioned(
          bottom: 0, left: 0, right: 0,
          child: Container(
            height: 28,
            decoration: const BoxDecoration(
              color: _kBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
          ),
        ),
      ],
    );
  }

  // ── STATUS CARDS ────────────────────────────────────────────────────────────

  Widget _buildStatusCards(BuildContext context) {
    final ap = context.watch<AlatProvider>();

    if (ap.isLoading) {
      return Row(
        children: [
          Expanded(child: ShimmerBox(height: 100, radius: 18)),
          const SizedBox(width: 12),
          Expanded(child: ShimmerBox(height: 100, radius: 18)),
          const SizedBox(width: 12),
          Expanded(child: ShimmerBox(height: 100, radius: 18)),
        ],
      );
    }

    final total    = ap.totalAlat;
    final normal   = ap.totalNormal;
    final rusak    = ap.totalRusak;
    final gangguan = ap.totalGangguan;
    final masalah  = rusak + gangguan;
    final performa = total == 0 ? 0 : ((normal / total) * 100).round();
    final perfColor = performa >= 80
        ? _kGreen
        : performa >= 50
            ? _kOrange
            : _kRed;

    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.devices_rounded,
            label: 'Total Alat',
            value: '$total',
            sub: 'Unit terdaftar',
            color: _kBlue,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: _StatCard(
            icon: Icons.speed_rounded,
            label: 'Performa',
            value: '$performa%',
            sub: performa >= 80
                ? '✓ Baik'
                : performa >= 50
                    ? '⚠ Sedang'
                    : '✕ Buruk',
            color: perfColor,
            showDonut: true,
            donutPercent: performa / 100,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: _StatCard(
            icon: masalah > 0
                ? Icons.warning_rounded
                : Icons.check_circle_rounded,
            label: 'Masalah',
            value: '$masalah',
            sub: masalah == 0 ? '✓ Semua normal' : '${rusak}R • ${gangguan}G',
            color: rusak > 0
                ? _kRed
                : gangguan > 0
                    ? _kOrange
                    : _kGreen,
          ),
        ),
      ],
    );
  }

  // ── TREN PERFORMA 7 HARI ─────────────────────────────────────────────────────

  Widget _buildTrenPerforma(BuildContext context) {
    final hist = context.watch<HistoryProvider>();

    if (hist.isLoading) {
      return const ShimmerBox(height: 210, radius: 20);
    }

    final trend = hist.trenPerforma7Hari;
    final allFlat = trend.every((v) => v == 100.0);
    if (allFlat && hist.semuaRiwayat.isEmpty) {
      return const SizedBox.shrink();
    }

    return _TrenPerformaCard(trend: trend);
  }


  // ── QUICK ACTIONS ────────────────────────────────────────────────────────────

  Widget _buildQuickActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickActionBtn(
            icon: Icons.edit_note_rounded,
            label: 'Input Log',
            color: _kBlue,
            onTap: () => onNavigate(1),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickActionBtn(
            icon: Icons.report_problem_rounded,
            label: 'Kerusakan',
            color: _kRed,
            onTap: () => onNavigate(3),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickActionBtn(
            icon: Icons.history_rounded,
            label: 'Riwayat',
            color: _kOrange,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HistoryScreen()),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickActionBtn(
            icon: Icons.qr_code_scanner_rounded,
            label: 'Scan',
            color: const Color(0xFF7C3AED),
            onTap: () => onNavigate(2),
          ),
        ),
      ],
    );
  }

  // ── KATEGORI ALAT (3 kotak + lihat semua) ──────────────────────────────────

  Widget _buildKategoriAlat(BuildContext context) {
    final ap = context.watch<AlatProvider>();

    final Map<String, List<AlatModel>> grouped = {};
    for (final a in ap.semuaAlat) {
      final k = _getKategori(a.namaAlat);
      grouped.putIfAbsent(k, () => []).add(a);
    }
    final entries = grouped.entries.toList();
    // Hanya tampilkan 3 pertama di home
    final displayed = entries.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4, height: 18,
              decoration: BoxDecoration(color: _kBlue, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(width: 10),
            const Text('Kategori Alat',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _kText)),
            const Spacer(),
            if (!ap.isLoading && entries.isNotEmpty)
              GestureDetector(
                onTap: () => _showSemuaKategori(context, entries),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _kBlue.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lihat semua',
                        style: TextStyle(
                          fontSize: 12,
                          color: _kBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(Icons.chevron_right_rounded, size: 15, color: _kBlue),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),

        if (ap.isLoading)
          Row(
            children: List.generate(3, (i) => Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i < 2 ? 10 : 0),
                child: ShimmerBox(height: 110, radius: 16),
              ),
            )),
          )
        else if (entries.isEmpty)
          _EmptyWidget(
            msg: 'Belum ada data alat',
            icon: Icons.qr_code_scanner_rounded,
            actionLabel: 'Scan Alat Pertama',
            onAction: () => onNavigate(2),
          )
        else
          Row(
            children: List.generate(displayed.length, (i) {
              final entry = displayed[i];
              final list  = entry.value;
              final normalCnt   = list.where((a) => a.kondisiTerakhir.toLowerCase() == 'normal').length;
              final gangguanCnt = list.where((a) => a.kondisiTerakhir.toLowerCase() == 'gangguan').length;
              final rusakCnt    = list.where((a) => a.kondisiTerakhir.toLowerCase() == 'rusak').length;
              final statusColor = rusakCnt > 0 ? _kRed : gangguanCnt > 0 ? _kOrange : _kGreen;
              final baseColor   = _getKategoriColor(i);
              final globalIndex = i; // index untuk warna

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i < displayed.length - 1 ? 10 : 0),
                  child: _KategoriCard(
                    icon: _getIconKategori(entry.key),
                    label: entry.key,
                    total: list.length,
                    normalCnt: normalCnt,
                    gangguanCnt: gangguanCnt,
                    rusakCnt: rusakCnt,
                    statusColor: statusColor,
                    baseColor: baseColor,
                  ),
                ),
              );
            }),
          ),
      ],
    );
  }

  void _showSemuaKategori(
      BuildContext context, List<MapEntry<String, List<AlatModel>>> entries) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SemuaKategoriSheet(
        entries: entries,
        getIconKategori: _getIconKategori,
        getKategoriColor: _getKategoriColor,
      ),
    );
  }

    // ── RIWAYAT TERBARU ──────────────────────────────────────────────────────────

  Widget _buildRiwayatTerbaru(BuildContext context) {
    final hist = context.watch<HistoryProvider>();
    final list = hist.riwayatTerbaru;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4, height: 18,
                decoration: BoxDecoration(
                  color: _kBlue,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Riwayat Terbaru',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _kText,
                ),
              ),
              const Spacer(),
              Builder(builder: (ctx) {
                return InkWell(
                  onTap: () => Navigator.push(
                    ctx,
                    MaterialPageRoute(
                        builder: (_) => const HistoryScreen()),
                  ),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    child: Text(
                      'Lihat semua',
                      style: TextStyle(
                        fontSize: 12,
                        color: _kBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
          const SizedBox(height: 14),
          if (hist.isLoading)
            Column(
              children: List.generate(
                3,
                (_) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ShimmerBox(height: 60, radius: 12),
                ),
              ),
            )
          else if (list.isEmpty)
            _EmptyWidget(msg: 'Belum ada riwayat log tercatat')
          else ...[
            ...list.asMap().entries.map((e) => Column(
                  children: [
                    _RiwayatTile(item: e.value),
                    if (e.key < list.length - 1)
                      const Divider(height: 1, indent: 56),
                  ],
                )),
          ],
        ],
      ),
    );
  }
}

// ─── SEMUA KATEGORI BOTTOM SHEET ──────────────────────────────────────────────

class _SemuaKategoriSheet extends StatelessWidget {
  final List<MapEntry<String, List<AlatModel>>> entries;
  final IconData Function(String) getIconKategori;
  final Color Function(int) getKategoriColor;

  const _SemuaKategoriSheet({
    required this.entries,
    required this.getIconKategori,
    required this.getKategoriColor,
  });

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: _kBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Row(
                children: [
                  Container(
                    width: 4, height: 18,
                    decoration: BoxDecoration(
                      color: _kBlue,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Semua Kategori Alat',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _kText,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${entries.length} kategori',
                    style: const TextStyle(fontSize: 12, color: _kSub),
                  ),
                ],
              ),
            ),
            // Grid kategori
            Expanded(
              child: GridView.builder(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.88,
                ),
                itemCount: entries.length,
                itemBuilder: (_, i) {
                  final entry = entries[i];
                  final list  = entry.value;
                  final normalCnt   = list.where((a) => a.kondisiTerakhir.toLowerCase() == 'normal').length;
                  final gangguanCnt = list.where((a) => a.kondisiTerakhir.toLowerCase() == 'gangguan').length;
                  final rusakCnt    = list.where((a) => a.kondisiTerakhir.toLowerCase() == 'rusak').length;
                  final statusColor = rusakCnt > 0 ? _kRed : gangguanCnt > 0 ? _kOrange : _kGreen;
                  final baseColor   = getKategoriColor(i);

                  return _KategoriCard(
                    icon: getIconKategori(entry.key),
                    label: entry.key,
                    total: list.length,
                    normalCnt: normalCnt,
                    gangguanCnt: gangguanCnt,
                    rusakCnt: rusakCnt,
                    statusColor: statusColor,
                    baseColor: baseColor,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── PROFILE BODY ─────────────────────────────────────────────────────────────

class _ProfileBody extends StatelessWidget {
  final Future<void> Function() onLogout;
  const _ProfileBody({required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final nama = auth.namaUser ?? 'User';
    final user = auth.user;
    final role =
        (user?['role'] ?? user?['jabatan'] ?? 'Teknisi').toString();
    final bandara =
        (user?['nama_bandara']?.toString() ?? 'Kertajati');

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
        child: Column(
          children: [
            // Hero card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_kBlueDark, _kBlueMid],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: _kBlue.withOpacity(0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 76, height: 76,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Colors.white.withOpacity(0.50), width: 2),
                    ),
                    child: Center(
                      child: Text(
                        (nama.isNotEmpty ? nama[0] : 'U').toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(nama,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      role,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Info
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _ProfileTile(
                      icon: Icons.badge_outlined,
                      label: 'Nama',
                      value: nama),
                  const Divider(height: 1, indent: 52),
                  _ProfileTile(
                      icon: Icons.work_outline_rounded,
                      label: 'Role',
                      value: role),
                  const Divider(height: 1, indent: 52),
                  _ProfileTile(
                      icon: Icons.flight_takeoff_rounded,
                      label: 'Bandara',
                      value: bandara),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Logout
            GestureDetector(
              onTap: () => _showLogoutDialog(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _kRed.withOpacity(0.20)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.logout_rounded, color: _kRed, size: 22),
                    SizedBox(width: 12),
                    Text('Keluar Akun',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _kRed)),
                    Spacer(),
                    Icon(Icons.chevron_right_rounded,
                        color: _kRed, size: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64, height: 64,
                decoration: const BoxDecoration(
                    color: Color(0xFFFEF2F2), shape: BoxShape.circle),
                child: const Icon(Icons.logout_rounded,
                    color: _kRed, size: 32),
              ),
              const SizedBox(height: 16),
              const Text('Keluar Akun?',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _kText)),
              const SizedBox(height: 8),
              const Text(
                  'Anda akan keluar dari akun ini.\nYakin ingin melanjutkan?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: _kSub)),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding:
                            const EdgeInsets.symmetric(vertical: 13),
                        side: const BorderSide(
                            color: Color(0xFFE2E8F0)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Batal',
                          style: TextStyle(
                              color: _kSub,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        await onLogout();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kRed,
                        foregroundColor: Colors.white,
                        padding:
                            const EdgeInsets.symmetric(vertical: 13),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Keluar',
                          style:
                              TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileTile(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: _kBlue.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: _kBlue, size: 18),
          ),
          const SizedBox(width: 14),
          Text(label,
              style: const TextStyle(fontSize: 13, color: _kSub)),
          const Spacer(),
          Text(value,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _kText)),
        ],
      ),
    );
  }
}

// ─── WIDGET COMPONENTS ────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String sub;
  final Color color;
  final bool showDonut;
  final double donutPercent;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
    this.showDonut = false,
    this.donutPercent = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.10),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          showDonut
              ? SizedBox(
                  width: 40, height: 40,
                  child: CustomPaint(
                      painter: _DonutPainter(
                          percent: donutPercent, color: color)),
                )
              : Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
              height: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: _kSub,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            sub,
            style: TextStyle(
              fontSize: 9,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.10),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KategoriCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int total;
  final int normalCnt;
  final int gangguanCnt;
  final int rusakCnt;
  final Color statusColor;
  final Color baseColor;

  const _KategoriCard({
    required this.icon,
    required this.label,
    required this.total,
    required this.normalCnt,
    required this.gangguanCnt,
    required this.rusakCnt,
    required this.statusColor,
    required this.baseColor,
  });

  String get _statusLabel {
    if (rusakCnt > 0) return 'Rusak';
    if (gangguanCnt > 0) return 'Gangguan';
    return 'Normal';
  }

  @override
  Widget build(BuildContext context) {
    // Desain card: tinggi fix 110 — tanpa Spacer/Expanded, lebar fleksibel
    return Container(
      height: 110,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: baseColor.withOpacity(0.13),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon box
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: baseColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: baseColor, size: 19),
            ),
            const SizedBox(height: 8),
            // Label
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _kText,
                height: 1.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            // Jumlah unit + dot status
            Row(
              children: [
                Text(
                  '$total unit',
                  style: const TextStyle(fontSize: 9, color: _kSub),
                ),
                const Spacer(),
                Container(
                  width: 7, height: 7,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RiwayatTile extends StatelessWidget {
  final HistoryItem item;
  const _RiwayatTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: item.statusColor.withOpacity(0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(item.icon, color: item.statusColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.namaLengkap,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: _kText,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: item.statusColor.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        item.statusLabel,
                        style: TextStyle(
                          color: item.statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      DateFormat('dd MMM', 'id_ID').format(item.tanggal),
                      style:
                          const TextStyle(color: _kSub, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${item.persentaseNormal}%',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: item.statusColor,
                ),
              ),
              Text(
                '${item.durasiJam}j ops',
                style: const TextStyle(fontSize: 10, color: _kSub),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── SKELETON & HELPER WIDGETS ────────────────────────────────────────────────

class _SkeletonBox extends StatelessWidget {
  final double height;
  final double? width;
  final double radius;

  const _SkeletonBox(
      {required this.height, this.width, required this.radius});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _EmptyWidget extends StatelessWidget {
  final String msg;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyWidget({
    required this.msg,
    this.icon = Icons.inbox_rounded,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Column(
          children: [
            Icon(icon, color: Colors.grey.shade300, size: 40),
            const SizedBox(height: 8),
            Text(
              msg,
              style: const TextStyle(color: _kSub, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 14),
              GestureDetector(
                onTap: onAction,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 9),
                  decoration: BoxDecoration(
                    color: _kBlue,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    actionLabel!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── TREN PERFORMA CARD (chart animasi + stat ringkas) ─────────────────────────

class _TrenPerformaCard extends StatefulWidget {
  final List<double> trend; // 7 nilai, lama → baru (hari ini)
  const _TrenPerformaCard({required this.trend});

  @override
  State<_TrenPerformaCard> createState() => _TrenPerformaCardState();
}

class _TrenPerformaCardState extends State<_TrenPerformaCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _progress = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trend = widget.trend;
    final avg = trend.reduce((a, b) => a + b) / trend.length;
    final tertinggi = trend.reduce(math.max);
    final terendah = trend.reduce(math.min);
    final hariIni = trend.last;
    final kemarin = trend.length > 1 ? trend[trend.length - 2] : hariIni;
    final naik = hariIni >= kemarin;

    Color trendColor(double v) => _kBlueMid;

    final lineColor = _kBlueMid;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_kCard, lineColor.withOpacity(0.035)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header: judul + badge naik/turun ──
          Row(
            children: [
              Container(
                width: 4, height: 18,
                decoration: BoxDecoration(
                  color: _kBlue,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Tren Performa 7 Hari',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _kText,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: (naik ? _kGreen : _kRed).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      naik
                          ? Icons.trending_up_rounded
                          : Icons.trending_down_rounded,
                      size: 13,
                      color: naik ? _kGreen : _kRed,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${(hariIni - kemarin).abs().toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: naik ? _kGreen : _kRed,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),

          // ── Angka besar hari ini ──
          AnimatedBuilder(
            animation: _progress,
            builder: (_, __) => Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${(hariIni * _progress.value).round()}',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: trendColor(hariIni),
                    height: 1,
                  ),
                ),
                Text(
                  '%',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: trendColor(hariIni).withOpacity(0.7),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      'performa hari ini',
                      style: TextStyle(fontSize: 11.5, color: _kSub),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── Chart ──
          AnimatedBuilder(
            animation: _progress,
            builder: (_, __) => SizedBox(
              height: 120,
              width: double.infinity,
              child: CustomPaint(
                painter: _TrenChartPainter(
                  dataPoints: trend,
                  progress: _progress.value,
                  lineColor: lineColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // ── Label hari (hari ini ditonjolkan) ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final day = DateTime.now().subtract(Duration(days: 6 - i));
              final isToday = i == 6;
              return Text(
                isToday ? 'Hari ini' : DateFormat('EEE', 'id_ID').format(day),
                style: TextStyle(
                  fontSize: isToday ? 10.5 : 10,
                  fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                  color: isToday ? lineColor : _kSub,
                ),
              );
            }),
          ),

          const SizedBox(height: 16),
          Container(height: 1, color: Colors.grey.shade100),
          const SizedBox(height: 12),

          // ── Stat ringkas: rata-rata, tertinggi, terendah ──
          Row(
            children: [
              _MiniStat(
                  label: 'Rata-rata',
                  value: '${avg.round()}%',
                  color: _kBlueMid),
              _DividerDot(),
              _MiniStat(
                  label: 'Tertinggi',
                  value: '${tertinggi.round()}%',
                  color: _kBlueMid),
              _DividerDot(),
              _MiniStat(
                  label: 'Terendah',
                  value: '${terendah.round()}%',
                  color: _kBlueMid),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MiniStat(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, color: _kSub),
          ),
        ],
      ),
    );
  }
}

class _DividerDot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 26,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: Colors.grey.shade100,
    );
  }
}

class _TrenChartPainter extends CustomPainter {
  final List<double> dataPoints;
  final double progress; // 0 → 1, animasi gambar grafik
  final Color lineColor;

  const _TrenChartPainter({
    required this.dataPoints,
    required this.progress,
    required this.lineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (dataPoints.isEmpty) return;

    const topPad = 22.0;
    const bottomPad = 8.0;
    final chartH = size.height - topPad - bottomPad;

    // ── Grid garis putus-putus horizontal (25/50/75/100) ──
    final gridPaint = Paint()
      ..color = Colors.grey.shade200
      ..strokeWidth = 1;
    for (final pct in [0.0, 0.5, 1.0]) {
      final y = topPad + chartH * (1 - pct);
      _drawDashedLine(canvas, Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final step = dataPoints.length <= 1
        ? size.width
        : size.width / (dataPoints.length - 1);

    final allPts = List.generate(dataPoints.length, (i) {
      final v = (dataPoints[i].clamp(0, 100)) / 100;
      return Offset(i * step, topPad + chartH * (1 - v));
    });

    // ── Animasi: hanya gambar sebagian titik sesuai progress ──
    final visibleCount =
        (dataPoints.length * progress).clamp(1, dataPoints.length).toDouble();
    final fullIdx = visibleCount.floor();
    final frac = visibleCount - fullIdx;

    final pts = <Offset>[...allPts.take(fullIdx)];
    if (fullIdx < allPts.length && fullIdx > 0) {
      final a = allPts[fullIdx - 1];
      final b = allPts[fullIdx];
      pts.add(Offset.lerp(a, b, frac)!);
    } else if (fullIdx == 0 && allPts.isNotEmpty) {
      pts.add(allPts[0]);
    }
    if (pts.length < 2) return;

    // ── Smooth path ──
    Path buildSmoothPath(List<Offset> p) {
      final path = Path()..moveTo(p.first.dx, p.first.dy);
      for (int i = 0; i < p.length - 1; i++) {
        final cp1 = Offset((p[i].dx + p[i + 1].dx) / 2, p[i].dy);
        final cp2 = Offset((p[i].dx + p[i + 1].dx) / 2, p[i + 1].dy);
        path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, p[i + 1].dx, p[i + 1].dy);
      }
      return path;
    }

    final linePath = buildSmoothPath(pts);

    // ── Area fill dengan gradient ──
    final fillPath = Path.from(linePath)
      ..lineTo(pts.last.dx, size.height - bottomPad)
      ..lineTo(pts.first.dx, size.height - bottomPad)
      ..close();

    final fillShader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [lineColor.withOpacity(0.28), lineColor.withOpacity(0.0)],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, Paint()..shader = fillShader);

    // ── Garis dengan gradient horizontal halus ──
    final lineShader = LinearGradient(
      colors: [lineColor.withOpacity(0.55), lineColor],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(
      linePath,
      Paint()
        ..shader = lineShader
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // ── Titik-titik ──
    for (int i = 0; i < fullIdx; i++) {
      final isPeak = dataPoints[i] == dataPoints.reduce(math.max);
      canvas.drawCircle(allPts[i], isPeak ? 4.5 : 3, Paint()..color = Colors.white);
      canvas.drawCircle(
        allPts[i],
        isPeak ? 4.5 : 3,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // ── Titik terakhir (hari ini): glow + dot besar ──
    if (progress > 0.95) {
      final last = allPts.last;
      canvas.drawCircle(
        last, 11,
        Paint()
          ..color = lineColor.withOpacity(0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(last, 5.5, Paint()..color = lineColor);
      canvas.drawCircle(last, 5.5, Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);

      // Label nilai di atas titik terakhir
      final tp = TextPainter(
        text: TextSpan(
          text: '${dataPoints.last.round()}%',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: lineColor,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      double labelX = last.dx - tp.width / 2;
      labelX = labelX.clamp(0, size.width - tp.width);
      tp.paint(canvas, Offset(labelX, (last.dy - 20).clamp(0, size.height)));
    }
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const dashWidth = 4.0;
    const dashSpace = 4.0;
    final totalDist = (end - start).distance;
    final dir = (end - start) / totalDist;
    double covered = 0;
    while (covered < totalDist) {
      final from = start + dir * covered;
      final to = start + dir * math.min(covered + dashWidth, totalDist);
      canvas.drawLine(from, to, paint);
      covered += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _TrenChartPainter old) =>
      old.progress != progress || old.dataPoints != dataPoints;
}

// ─── CUSTOM PAINTERS ──────────────────────────────────────────────────────────

class _DonutPainter extends CustomPainter {
  final double percent;
  final Color color;
  const _DonutPainter({required this.percent, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r  = size.width / 2 - 5;
    const sw = 5.5;

    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      -math.pi / 2, math.pi * 2, false,
      Paint()
        ..color = Colors.grey.shade200
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      -math.pi / 2, math.pi * 2 * percent, false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw
        ..strokeCap = StrokeCap.round,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: '${(percent * 100).round()}%',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.percent != percent || old.color != color;
}

class _LineChartPainter extends CustomPainter {
  final List<double> dataPoints;
  final Color lineColor;
  final Color fillColor;

  const _LineChartPainter({
    required this.dataPoints,
    required this.lineColor,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (dataPoints.isEmpty) return;

    // Grid lines
    final gridPaint = Paint()
      ..color = Colors.grey.shade100
      ..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      final y = size.height -
          (i / 4) * size.height * 0.90 -
          size.height * 0.05;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final step = dataPoints.length <= 1
        ? size.width
        : size.width / (dataPoints.length - 1);
    final pts = List.generate(dataPoints.length, (i) {
      return Offset(
        i * step,
        size.height -
            (dataPoints[i] / 100) * size.height * 0.85 -
            size.height * 0.05,
      );
    });

    // Fill area
    final fill = Path()..moveTo(pts.first.dx, size.height);
    for (int i = 0; i < pts.length - 1; i++) {
      final cp1 = Offset((pts[i].dx + pts[i + 1].dx) / 2, pts[i].dy);
      final cp2 =
          Offset((pts[i].dx + pts[i + 1].dx) / 2, pts[i + 1].dy);
      fill.cubicTo(
          cp1.dx, cp1.dy, cp2.dx, cp2.dy, pts[i + 1].dx, pts[i + 1].dy);
    }
    fill
      ..lineTo(pts.last.dx, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = fillColor);

    // Line
    final linePath = Path()
      ..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 0; i < pts.length - 1; i++) {
      final cp1 = Offset((pts[i].dx + pts[i + 1].dx) / 2, pts[i].dy);
      final cp2 =
          Offset((pts[i].dx + pts[i + 1].dx) / 2, pts[i + 1].dy);
      linePath.cubicTo(
          cp1.dx, cp1.dy, cp2.dx, cp2.dy, pts[i + 1].dx, pts[i + 1].dy);
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = lineColor
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Dots
    for (int i = 0; i < pts.length; i++) {
      final isLast = i == pts.length - 1;
      canvas.drawCircle(
          pts[i], isLast ? 6 : 3.5, Paint()..color = lineColor);
      canvas.drawCircle(
          pts[i], isLast ? 3.5 : 2, Paint()..color = Colors.white);
    }

    // Label nilai terakhir
    final tp = TextPainter(
      text: TextSpan(
        text: '${dataPoints.last.round()}%',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: lineColor,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    tp.paint(
        canvas, Offset(pts.last.dx - tp.width / 2, pts.last.dy - 20));
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter old) =>
      old.dataPoints != dataPoints;
}