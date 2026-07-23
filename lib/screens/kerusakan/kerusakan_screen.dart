import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/kerusakan_provider.dart';
import '../../models/kerusakan_model.dart';

// ─── WARNA (konsisten dengan home_screen) ────────────────────────────────────
const _kBlue      = Color(0xFF1A3BB3);
const _kBlueDark  = Color(0xFF142D8A);
const _kBlueMid   = Color(0xFF2251CC);
const _kBlueLight = Color(0xFF3D6BDF);
const _kGreen     = Color(0xFF22C55E);
const _kGreenDark = Color(0xFF16A34A);
const _kOrange    = Color(0xFFF59E0B);
const _kRed       = Color(0xFFEF4444);
const _kRedDark   = Color(0xFFDC2626);
const _kBg        = Color(0xFFF0F3FA);
const _kCard      = Colors.white;
const _kText      = Color(0xFF1A1A2E);
const _kSub       = Color(0xFF64748B);

class KerusakanScreen extends StatefulWidget {
  const KerusakanScreen({super.key});

  @override
  State<KerusakanScreen> createState() => _KerusakanScreenState();
}

class _KerusakanScreenState extends State<KerusakanScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _headerAnim;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _headerAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  void _onTabChanged() {
    // Saat user membuka tab "Selesai" (index 1), tandai semua item
    // yang sedang tampil sebagai sudah dilihat -> badge hijau hilang.
    if (!mounted) return; // hindari akses context setelah widget di-dispose
    if (!_tabController.indexIsChanging && _tabController.index == 1) {
      context.read<KerusakanProvider>().markSelesaiAsSeen();
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _headerAnim.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await context.read<KerusakanProvider>().fetchKerusakan();
  }

  String _formatTanggal(String raw) {
    try {
      final dt = DateTime.parse(raw);
      return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(dt);
    } catch (_) {
      return raw;
    }
  }

  // ─── BUILD ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _kBg,
        body: Consumer<KerusakanProvider>(
          builder: (context, provider, _) {
            return NestedScrollView(
              headerSliverBuilder: (ctx, _) => [
                SliverToBoxAdapter(
                  child: _buildHeader(provider),
                ),
              ],
              body: provider.isLoading
                  ? const _LoadingState()
                  : provider.errorMessage != null
                      ? _ErrorState(
                          message: provider.errorMessage!,
                          onRetry: _loadData,
                        )
                      : Column(
                          children: [
                            _buildTabBar(),
                            Expanded(
                              child: TabBarView(
                                controller: _tabController,
                                children: [
                                  _KerusakanList(
                                    items: provider.kerusakanAktif,
                                    isAktif: true,
                                    onRefresh: _loadData,
                                    onSelesaikan: _showSelesaikanDialog,
                                    formatTanggal: _formatTanggal,
                                  ),
                                  _KerusakanList(
                                    items: provider.kerusakanSelesai,
                                    isAktif: false,
                                    onRefresh: _loadData,
                                    onSelesaikan: _showSelesaikanDialog,
                                    formatTanggal: _formatTanggal,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
            );
          },
        ),
      ),
    );
  }

  // ─── HEADER ──────────────────────────────────────────────────────────────

  Widget _buildHeader(KerusakanProvider provider) {
    final aktif   = provider.kerusakanAktif.length;
    final selesai = provider.kerusakanSelesai.length;
    final berat   = provider.kerusakanAktif
        .where((k) => k.kategoriKerusakan.toLowerCase() == 'berat')
        .length;

    return AnimatedBuilder(
      animation: _headerAnim,
      builder: (_, __) {
        final t = CurvedAnimation(
          parent: _headerAnim,
          curve: Curves.easeOut,
        ).value;

        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_kBlueDark, _kBlue, _kBlueMid],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: Stack(
            children: [
              // Dekorasi lingkaran
              Positioned(
                top: -40, right: -40,
                child: Opacity(
                  opacity: 0.07,
                  child: Container(
                    width: 180, height: 180,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 40, right: 80,
                child: Opacity(
                  opacity: 0.05,
                  child: Container(
                    width: 70, height: 70,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 20, left: -20,
                child: Opacity(
                  opacity: 0.06,
                  child: Container(
                    width: 110, height: 110,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Judul
                      Opacity(
                        opacity: t,
                        child: Transform.translate(
                          offset: Offset(0, -10 * (1 - t)),
                          child: Row(
                            children: [
                              Container(
                                width: 40, height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.25),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.report_problem_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Kerusakan',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  Text(
                                    'Laporan kerusakan alat',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.70),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              // Tombol refresh
                              GestureDetector(
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  _loadData();
                                },
                                child: Container(
                                  width: 40, height: 40,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.25),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.refresh_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Stat chips row
                      Opacity(
                        opacity: t,
                        child: Transform.translate(
                          offset: Offset(0, 16 * (1 - t)),
                          child: Row(
                            children: [
                              _HeaderStatChip(
                                icon: Icons.warning_amber_rounded,
                                label: 'Aktif',
                                value: '$aktif',
                                color: aktif > 0 ? _kOrange : _kGreen,
                              ),
                              const SizedBox(width: 8),
                              _HeaderStatChip(
                                icon: Icons.error_rounded,
                                label: 'Berat',
                                value: '$berat',
                                color: berat > 0 ? _kRed : Colors.white.withOpacity(0.3),
                              ),
                              const SizedBox(width: 8),
                              _HeaderStatChip(
                                icon: Icons.check_circle_rounded,
                                label: 'Selesai',
                                value: '$selesai',
                                color: _kGreen,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── TAB BAR ─────────────────────────────────────────────────────────────

  Widget _buildTabBar() {
    return Consumer<KerusakanProvider>(
      builder: (_, provider, __) {
        final aktifCount   = provider.kerusakanAktif.length;
        final selesaiBaru  = provider.selesaiBaruCount;

        return Container(
          color: _kCard,
          child: TabBar(
            controller: _tabController,
            indicatorColor: _kBlueMid,
            indicatorWeight: 3,
            labelColor: _kBlueMid,
            unselectedLabelColor: _kSub,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
            tabs: [
              Tab(
                height: 46,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Aktif'),
                    if (aktifCount > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: _kRed,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$aktifCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Tab(
                height: 46,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Selesai'),
                    if (selesaiBaru > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: _kGreen,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$selesaiBaru',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── DIALOG SELESAIKAN ───────────────────────────────────────────────────

  void _showSelesaikanDialog(KerusakanModel item) {
    final keteranganCtrl = TextEditingController();
    final tindakanCtrl   = TextEditingController();
    DateTime tanggalDipilih = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateSheet) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: _kCard,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Handle bar
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(top: 12, bottom: 20),
                        width: 40, height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    // Judul sheet
                    Row(
                      children: [
                        Container(
                          width: 44, height: 44,
                          decoration: BoxDecoration(
                            color: _kGreen.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.task_alt_rounded,
                            color: _kGreen,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Selesaikan Kerusakan',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: _kText,
                                ),
                              ),
                              Text(
                                item.namaPeralatan,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: _kSub,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ── Tanggal selesai ──
                    _SheetLabel(
                      icon: Icons.calendar_today_rounded,
                      label: 'Tanggal Selesai',
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () async {
                        final picked = await _showDateTimePicker(
                            ctx, tanggalDipilih);
                        if (picked != null) {
                          setStateSheet(() => tanggalDipilih = picked);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 13),
                        decoration: BoxDecoration(
                          color: _kBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _kBlueMid.withOpacity(0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.event_rounded,
                              color: _kBlueMid,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              DateFormat('dd MMM yyyy, HH:mm', 'id_ID')
                                  .format(tanggalDipilih),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _kText,
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: _kSub,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // ── Tindakan ──
                    _SheetLabel(
                      icon: Icons.build_circle_rounded,
                      label: 'Tindakan Perbaikan',
                    ),
                    const SizedBox(height: 8),
                    _SheetTextField(
                      controller: tindakanCtrl,
                      hint: 'Contoh: Penggantian komponen belt conveyor',
                      maxLines: 2,
                    ),
                    const SizedBox(height: 18),

                    // ── Keterangan ──
                    _SheetLabel(
                      icon: Icons.notes_rounded,
                      label: 'Keterangan',
                    ),
                    const SizedBox(height: 8),
                    _SheetTextField(
                      controller: keteranganCtrl,
                      hint: 'Contoh: Belt berhasil diganti, alat berfungsi normal kembali',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 28),

                    // ── Tombol ──
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(
                                  color: Colors.grey.shade300),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            child: const Text(
                              'Batal',
                              style: TextStyle(
                                color: _kSub,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              if (tindakanCtrl.text.trim().isEmpty ||
                                  keteranganCtrl.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text(
                                        'Tindakan & keterangan wajib diisi'),
                                    backgroundColor: _kRed,
                                    behavior: SnackBarBehavior.floating,
                                    margin: const EdgeInsets.fromLTRB(
                                        16, 0, 16, 80),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                );
                                return;
                              }

                              final sukses = await context
                                  .read<KerusakanProvider>()
                                  .selesaikanKerusakan(
                                    idLaporan: item.idLaporan,
                                    tanggalSelesai: DateFormat(
                                            'yyyy-MM-dd HH:mm:ss')
                                        .format(tanggalDipilih),
                                    tindakan: tindakanCtrl.text.trim(),
                                    keterangan: keteranganCtrl.text.trim(),
                                  );

                              if (!mounted) return;
                              Navigator.pop(ctx);

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    sukses
                                        ? '✓ Kerusakan berhasil diselesaikan'
                                        : 'Gagal menyimpan data',
                                  ),
                                  backgroundColor:
                                      sukses ? _kGreenDark : _kRedDark,
                                  behavior: SnackBarBehavior.floating,
                                  margin: const EdgeInsets.fromLTRB(
                                      16, 0, 16, 80),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.task_alt_rounded, size: 18),
                            label: const Text('Tandai Selesai'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _kGreenDark,
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<DateTime?> _showDateTimePicker(
      BuildContext ctx, DateTime initial) async {
    final date = await showDatePicker(
      context: ctx,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      builder: (_, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _kBlueMid),
        ),
        child: child!,
      ),
    );
    if (date == null) return null;
    final time = await showTimePicker(
      context: ctx,
      initialTime: TimeOfDay.fromDateTime(initial),
      builder: (_, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _kBlueMid),
        ),
        child: child!,
      ),
    );
    if (time == null) return null;
    return DateTime(
        date.year, date.month, date.day, time.hour, time.minute);
  }
}

// ─── HEADER STAT CHIP ────────────────────────────────────────────────────────

class _HeaderStatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _HeaderStatChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 15),
          const SizedBox(width: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.75),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── LIST VIEW ───────────────────────────────────────────────────────────────

class _KerusakanList extends StatelessWidget {
  final List<KerusakanModel> items;
  final bool isAktif;
  final Future<void> Function() onRefresh;
  final void Function(KerusakanModel) onSelesaikan;
  final String Function(String) formatTanggal;

  const _KerusakanList({
    required this.items,
    required this.isAktif,
    required this.onRefresh,
    required this.onSelesaikan,
    required this.formatTanggal,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return _EmptyState(isAktif: isAktif);
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: _kBlueMid,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        itemCount: items.length,
        itemBuilder: (ctx, i) => _KerusakanCard(
          item: items[i],
          index: i,
          isAktif: isAktif,
          onSelesaikan: onSelesaikan,
          formatTanggal: formatTanggal,
        ),
      ),
    );
  }
}

// ─── CARD ────────────────────────────────────────────────────────────────────

class _KerusakanCard extends StatelessWidget {
  final KerusakanModel item;
  final int index;
  final bool isAktif;
  final void Function(KerusakanModel) onSelesaikan;
  final String Function(String) formatTanggal;

  const _KerusakanCard({
    required this.item,
    required this.index,
    required this.isAktif,
    required this.onSelesaikan,
    required this.formatTanggal,
  });

  _KategoriConfig get _kategoriCfg {
    switch (item.kategoriKerusakan.toLowerCase()) {
      case 'berat':
        return const _KategoriConfig(
          color: _kRed,
          bgColor: Color(0xFFFEF2F2),
          icon: Icons.error_rounded,
          label: 'BERAT',
        );
      case 'sedang':
        return const _KategoriConfig(
          color: _kOrange,
          bgColor: Color(0xFFFFFBEB),
          icon: Icons.warning_rounded,
          label: 'SEDANG',
        );
      case 'ringan':
        return const _KategoriConfig(
          color: _kGreen,
          bgColor: Color(0xFFF0FDF4),
          icon: Icons.info_rounded,
          label: 'RINGAN',
        );
      default:
        return const _KategoriConfig(
          color: _kSub,
          bgColor: Color(0xFFF1F5F9),
          icon: Icons.help_rounded,
          label: 'LAINNYA',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = _kategoriCfg;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + (index * 60).clamp(0, 400)),
      curve: Curves.easeOut,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 20 * (1 - t)),
          child: child,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: cfg.color.withOpacity(isAktif ? 0.10 : 0.05),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Accent bar kiri + header ──
              IntrinsicHeight(
                child: Row(
                  children: [
                    Container(
                      width: 5,
                      color: cfg.color,
                    ),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                        color: cfg.bgColor,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Icon kategori
                            Container(
                              width: 42, height: 42,
                              decoration: BoxDecoration(
                                color: cfg.color.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(cfg.icon, color: cfg.color, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.namaPeralatan,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                      color: _kText,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      // Badge kategori
                                      _Badge(
                                        label: cfg.label,
                                        color: cfg.color,
                                      ),
                                      const SizedBox(width: 6),
                                      // Badge status
                                      _Badge(
                                        label: isAktif ? 'AKTIF' : 'SELESAI',
                                        color: isAktif ? _kOrange : _kGreen,
                                      ),
                                    ],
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

              // ── Detail info ──
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  children: [
                    _InfoTile(
                      icon: Icons.construction_rounded,
                      label: 'Bagian Rusak',
                      value: item.bagianKerusakan,
                      iconColor: _kRed,
                    ),
                    _InfoTile(
                      icon: Icons.build_rounded,
                      label: 'Tindakan',
                      value: item.tindakan,
                      iconColor: _kBlueMid,
                    ),
                    _InfoTile(
                      icon: Icons.notes_rounded,
                      label: 'Keterangan',
                      value: item.keterangan ?? '-',
                      iconColor: _kSub,
                    ),
                    _InfoTile(
                      icon: Icons.timer_off_rounded,
                      label: 'Jam Terputus',
                      value: '${item.jamTerputus} jam',
                      iconColor: _kOrange,
                      valueColor: _kOrange,
                    ),
                    _InfoTile(
                      icon: Icons.schedule_rounded,
                      label: 'Tgl. Laporan',
                      value: formatTanggal(item.tanggalKerusakan),
                      iconColor: _kSub,
                    ),
                    if (item.tanggalSelesai != null)
                      _InfoTile(
                        icon: Icons.check_circle_rounded,
                        label: 'Tgl. Selesai',
                        value: formatTanggal(item.tanggalSelesai!),
                        iconColor: _kGreen,
                        valueColor: _kGreenDark,
                      ),
                  ],
                ),
              ),

              // ── Tombol selesaikan (hanya untuk aktif) ──
              if (isAktif) ...[
                const SizedBox(height: 14),
                Divider(height: 1, color: Colors.grey.shade100),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        onSelesaikan(item);
                      },
                      icon: const Icon(Icons.task_alt_rounded, size: 18),
                      label: const Text(
                        'Tandai Selesai',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kGreenDark,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
              ] else
                const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── BADGE ───────────────────────────────────────────────────────────────────

class _Badge extends StatelessWidget {
  final String label;
  final Color color;

  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

// ─── INFO TILE ───────────────────────────────────────────────────────────────

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;
  final Color? valueColor;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30, height: 30,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? _kText,
                    height: 1.3,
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

// ─── SHEET HELPER WIDGETS ────────────────────────────────────────────────────

class _SheetLabel extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SheetLabel({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: _kBlueMid),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _kText,
          ),
        ),
      ],
    );
  }
}

class _SheetTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int maxLines;

  const _SheetTextField({
    required this.controller,
    required this.hint,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 13, color: _kText),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade400),
        filled: true,
        fillColor: _kBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _kBlueMid.withOpacity(0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _kBlueMid, width: 1.5),
        ),
      ),
    );
  }
}

// ─── STATE WIDGETS ────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final bool isAktif;
  const _EmptyState({required this.isAktif});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90, height: 90,
              decoration: BoxDecoration(
                color: (isAktif ? _kGreen : _kBlueMid).withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isAktif
                    ? Icons.check_circle_outline_rounded
                    : Icons.history_toggle_off_rounded,
                size: 44,
                color: isAktif ? _kGreen : _kBlueMid,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isAktif
                  ? 'Tidak Ada Kerusakan Aktif'
                  : 'Belum Ada Yang Selesai',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _kText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isAktif
                  ? 'Semua alat dalam kondisi baik 👍'
                  : 'Riwayat kerusakan yang selesai\nakan muncul di sini',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.blueGrey.shade400,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: 4,
      itemBuilder: (_, i) => _SkeletonCard(index: i),
    );
  }
}

class _SkeletonCard extends StatefulWidget {
  final int index;
  const _SkeletonCard({required this.index});

  @override
  State<_SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<_SkeletonCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Container(
        height: 160,
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.blueGrey.withOpacity(0.08 + 0.06 * _c.value),
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: _kRed.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.wifi_off_rounded,
                  size: 38, color: _kRed),
            ),
            const SizedBox(height: 20),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: _kText),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kBlueMid,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── HELPER ──────────────────────────────────────────────────────────────────

class _KategoriConfig {
  final Color color;
  final Color bgColor;
  final IconData icon;
  final String label;

  const _KategoriConfig({
    required this.color,
    required this.bgColor,
    required this.icon,
    required this.label,
  });
}