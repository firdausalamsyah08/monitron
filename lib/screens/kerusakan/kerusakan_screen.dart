import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/kerusakan_provider.dart';
import '../../models/kerusakan_model.dart';

class KerusakanScreen extends StatefulWidget {
  const KerusakanScreen({super.key});

  @override
  State<KerusakanScreen> createState() => _KerusakanScreenState();
}

class _KerusakanScreenState extends State<KerusakanScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const Color primaryColor = Color(0xFF1A3BB3);
  static const Color dangerColor = Color(0xFFD32F2F);
  static const Color warningColor = Color(0xFFF57C00);
  static const Color successColor = Color(0xFF2E7D32);
  static const Color bgColor = Color(0xFFF4F6FB);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await context.read<KerusakanProvider>().fetchKerusakan();
  }

  Color _warnaBadge(String kategori) {
    switch (kategori.toLowerCase()) {
      case 'berat':
        return dangerColor;
      case 'sedang':
        return warningColor;
      case 'ringan':
        return successColor;
      default:
        return Colors.grey;
    }
  }

  IconData _ikonBadge(String kategori) {
    switch (kategori.toLowerCase()) {
      case 'berat':
        return Icons.error_rounded;
      case 'sedang':
        return Icons.warning_rounded;
      case 'ringan':
        return Icons.info_rounded;
      default:
        return Icons.help_rounded;
    }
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
    return Scaffold(
      backgroundColor: bgColor,
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            expandedHeight: 120,
            floating: false,
            pinned: true,
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.fromLTRB(56, 0, 16, 48),
              title: const Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kerusakan',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    'Data laporan kerusakan alat',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white70,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
              background: Stack(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1A3BB3), Color(0xFF2B4FC7)],
                      ),
                    ),
                  ),
                  Positioned(
                    top: -20,
                    right: -10,
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.06),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 30,
                    right: 80,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.05),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -10,
                    left: -20,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.05),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: CustomPaint(
                      size: const Size(160, 120),
                      painter: _KerusakanAppBarPainter(),
                    ),
                  ),
                ],
              ),
            ),
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold),
              tabs: const [
                Tab(text: 'Aktif'),
                Tab(text: 'Selesai'),
              ],
            ),
          ),
        ],
        body: Consumer<KerusakanProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading) {
              return const Center(
                child: CircularProgressIndicator(color: primaryColor),
              );
            }
            if (provider.errorMessage != null) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.wifi_off_rounded, color: Colors.grey, size: 56),
                    const SizedBox(height: 12),
                    Text(
                      provider.errorMessage!,
                      style: const TextStyle(color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _loadData,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              );
            }
            return TabBarView(
              controller: _tabController,
              children: [
                _buildList(provider.kerusakanAktif, isAktif: true),
                _buildList(provider.kerusakanSelesai, isAktif: false),
              ],
            );
          },
        ),
      ),
    );
  }

  // ─── LIST ────────────────────────────────────────────────────────────────

  Widget _buildList(List<KerusakanModel> list, {required bool isAktif}) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isAktif ? Icons.check_circle_outline_rounded : Icons.history_rounded,
              color: Colors.grey.shade400,
              size: 64,
            ),
            const SizedBox(height: 12),
            Text(
              isAktif ? 'Tidak ada kerusakan aktif' : 'Belum ada kerusakan yang selesai',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        itemCount: list.length,
        itemBuilder: (context, i) => _buildCard(list[i], isAktif: isAktif),
      ),
    );
  }

  // ─── CARD ────────────────────────────────────────────────────────────────

  Widget _buildCard(KerusakanModel item, {required bool isAktif}) {
    final badgeColor = _warnaBadge(item.kategoriKerusakan);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: badgeColor.withOpacity(0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                Icon(_ikonBadge(item.kategoriKerusakan), color: badgeColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.namaPeralatan,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.kategoriKerusakan,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _infoRow(Icons.construction_rounded, 'Bagian Rusak', item.bagianKerusakan),
                const SizedBox(height: 8),
                _infoRow(Icons.build_rounded, 'Tindakan', item.tindakan),
                const SizedBox(height: 8),
                _infoRow(Icons.schedule_rounded, 'Tanggal', _formatTanggal(item.tanggalKerusakan)),
                const SizedBox(height: 8),
                _infoRow(Icons.timer_off_rounded, 'Jam Terputus', '${item.jamTerputus} jam'),
                const SizedBox(height: 8),
                _infoRow(Icons.notes_rounded, 'Keterangan', item.keterangan ?? '-'),
                if (item.tanggalSelesai != null) ...[
                  const SizedBox(height: 8),
                  _infoRow(
                    Icons.check_circle_rounded,
                    'Selesai',
                    _formatTanggal(item.tanggalSelesai!),
                    valueColor: successColor,
                  ),
                ],
                if (isAktif) ...[
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _showSelesaikanDialog(item),
                      icon: const Icon(Icons.task_alt_rounded, size: 18),
                      label: const Text('Tandai Selesai'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
  }

  // ─── INFO ROW ────────────────────────────────────────────────────────────

  Widget _infoRow(IconData icon, String label, String value, {Color? valueColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: primaryColor.withOpacity(0.6)),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 13, color: Color(0xFF444466)),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(
                  text: value,
                  style: TextStyle(color: valueColor ?? const Color(0xFF444466)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── SELESAIKAN ──────────────────────────────────────────────────────────

  void _showSelesaikanDialog(KerusakanModel item) {
    final keteranganCtrl = TextEditingController();
    final tindakanCtrl = TextEditingController();
    DateTime tanggalDipilih = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.task_alt_rounded, color: Color(0xFF2E7D32)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Selesaikan Kerusakan',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.namaPeralatan,
                  style: const TextStyle(fontWeight: FontWeight.bold, color: primaryColor),
                ),
                const SizedBox(height: 16),
                const Text('Tanggal Selesai', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () async {
                    final picked = await showDateTimePicker(ctx, tanggalDipilih);
                    if (picked != null) setStateDialog(() => tanggalDipilih = picked);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded, size: 16, color: primaryColor),
                        const SizedBox(width: 8),
                        Text(
                          DateFormat('dd MMM yyyy, HH:mm').format(tanggalDipilih),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Tindakan', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 6),
                TextField(
                  controller: tindakanCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'Contoh: Penggantian belt conveyor',
                    hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.all(10),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Keterangan', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 6),
                TextField(
                  controller: keteranganCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Contoh: Belt berhasil diganti, alat normal kembali',
                    hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.all(10),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (tindakanCtrl.text.trim().isEmpty || keteranganCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Tindakan dan keterangan wajib diisi')),
                  );
                  return;
                }

                final sukses = await context.read<KerusakanProvider>().selesaikanKerusakan(
                  idLaporan: item.idLaporan,
                  tanggalSelesai: DateFormat('yyyy-MM-dd HH:mm:ss').format(tanggalDipilih),
                  tindakan: tindakanCtrl.text.trim(),
                  keterangan: keteranganCtrl.text.trim(),
                );

                if (!mounted) return;

                Navigator.pop(ctx);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(sukses
                        ? 'Kerusakan berhasil diselesaikan'
                        : 'Gagal menyimpan data'),
                    backgroundColor: sukses ? successColor : Colors.red,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: successColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  // ─── DATE TIME PICKER ────────────────────────────────────────────────────

  Future<DateTime?> showDateTimePicker(BuildContext ctx, DateTime initial) async {
    final date = await showDatePicker(
      context: ctx,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (date == null) return null;

    final time = await showTimePicker(
      context: ctx,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;

    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }
} // ← TUTUP _KerusakanScreenState

// ─── PAINTER ─────────────────────────────────────────────────────────────────

class _KerusakanAppBarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.06)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 6; i++) {
      final offset = i * 22.0;
      canvas.drawLine(
        Offset(size.width - offset, 0),
        Offset(size.width, offset),
        paint,
      );
    }

    final paint2 = Paint()
      ..color = Colors.white.withOpacity(0.04)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
        Offset(size.width * 0.7, size.height * 0.3), 30, paint2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}