import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/alat_model.dart';
import '../../providers/alat_provider.dart';
import '../../providers/history_provider.dart';

class HistoryScreen extends StatefulWidget {
  final AlatModel? alat;

  const HistoryScreen({super.key, this.alat});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  AlatModel? _selectedAlat;
  int _selectedBulan = DateTime.now().month;
  int _selectedTahun = DateTime.now().year;
  String _searchQuery = '';

  static const Color _primary = Color(0xFF1A3BB3);
  static const Color _green = Color(0xFF22C55E);
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _red = Color(0xFFEF4444);
  static const Color _bgColor = Color(0xFFF4F6FB);

  static const _namaBulan = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];
  static const _namaBulanPendek = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.alat != null) {
        setState(() => _selectedAlat = widget.alat);
        _fetchHistory();
        return;
      }
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is AlatModel) {
        setState(() => _selectedAlat = args);
        _fetchHistory();
        return;
      }
      context.read<AlatProvider>().fetchAlat();
      // Fetch semua riwayat bulan ini untuk mode "Semua Alat"
      context.read<HistoryProvider>().fetchSemuaRiwayat(
        bulan: _selectedBulan,
        tahun: _selectedTahun,
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _fetchHistory() {
    if (_selectedAlat != null) {
      // Mode alat spesifik: fetch log alat itu untuk bulan & tahun terpilih
      context.read<HistoryProvider>().fetchHistory(
        idAlat: _selectedAlat!.idAlat,
        bulan: _selectedBulan,
        tahun: _selectedTahun,
      );
    } else {
      // Mode semua alat: fetch semua log bulan & tahun terpilih
      context.read<HistoryProvider>().fetchSemuaRiwayat(
        bulan: _selectedBulan,
        tahun: _selectedTahun,
      );
    }
  }

  Color _kondisiColor(String k) {
    switch (k) {
      case 'Normal':   return _green;
      case 'Gangguan': return _orange;
      case 'Rusak':    return _red;
      default:         return Colors.grey;
    }
  }

  IconData _kondisiIcon(String k) {
    switch (k) {
      case 'Normal':   return Icons.check_circle_rounded;
      case 'Gangguan': return Icons.warning_rounded;
      case 'Rusak':    return Icons.cancel_rounded;
      default:         return Icons.help_outline;
    }
  }

  String _formatTanggalHeader(String tanggal) {
    try {
      final dt = DateTime.parse(tanggal);
      return DateFormat('d MMMM yyyy', 'id_ID').format(dt);
    } catch (_) {
      return tanggal;
    }
  }

  String _formatJam(String? jam) {
    if (jam == null) return '';
    // jam bisa "08:30:00" → ambil HH:mm
    final parts = jam.split(':');
    if (parts.length >= 2) return '${parts[0]}:${parts[1]}';
    return jam;
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _bgColor,
        body: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  // ─── HEADER ──────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    final canPop = Navigator.canPop(context);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A3BB3), Color(0xFF2B4FC7)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Title row ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  if (canPop)
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 36,
                        height: 36,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  const Expanded(
                    child: Text(
                      'Riwayat',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.filter_list_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),

            // ── Search bar ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B)),
                  decoration: InputDecoration(
                    hintText: 'Cari alat atau lokasi...',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF94A3B8),
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF94A3B8),
                      size: 20,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),

            // ── Filter pills ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  // Dropdown alat
                  Expanded(
                    child: _buildFilterPill(
                      label: _selectedAlat?.namaAlat ?? 'Semua Alat',
                      onTap: _showAlatPicker,
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Dropdown bulan-tahun
                  Expanded(
                    child: _buildFilterPill(
                      label: '${_namaBulan[_selectedBulan - 1]} $_selectedTahun',
                      onTap: _showBulanPicker,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterPill({required String label, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Colors.white70,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  // ─── BODY ────────────────────────────────────────────────────────────────

  Widget _buildBody() {
    return Consumer<HistoryProvider>(
      builder: (ctx, provider, _) {
        if (provider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: _primary),
          );
        }

        if (provider.error != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 12),
                Text(provider.error!,
                    style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _fetchHistory,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          );
        }

        // Gunakan semuaRiwayat kalau belum pilih alat (tanpa limit 3)
        final rawList = _selectedAlat != null
            ? provider.historyList
            : provider.semuaRiwayat
                .map((e) => {
                      'tanggal': e.tanggal.toIso8601String().split('T')[0],
                      'kondisi': e.statusLabel,
                      'catatan': e.namaLengkap,
                      'jam_operasional': e.durasiJam,
                      'jam_terputus': e.gangguanJam,
                      'performa': e.persentaseNormal,
                      'created_at': '${e.tanggal.hour.toString().padLeft(2,'0')}:${e.tanggal.minute.toString().padLeft(2,'0')}',
                    })
                .toList();

        // Filter search
        final filtered = _searchQuery.isEmpty
            ? rawList
            : rawList.where((e) {
                final q = _searchQuery.toLowerCase();
                return (e['catatan']?.toString().toLowerCase().contains(q) ??
                        false) ||
                    (e['kondisi']?.toString().toLowerCase().contains(q) ??
                        false) ||
                    (e['tanggal']?.toString().contains(q) ?? false);
              }).toList();

        if (filtered.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.history, size: 64, color: Colors.grey[300]),
                const SizedBox(height: 12),
                Text(
                  'Tidak ada data ditemukan',
                  style: TextStyle(color: Colors.grey[500], fontSize: 15),
                ),
              ],
            ),
          );
        }

        // Group by tanggal
        final Map<String, List<Map<String, dynamic>>> grouped = {};
        for (final item in filtered) {
          final tgl = item['tanggal']?.toString() ?? '';
          grouped.putIfAbsent(tgl, () => []).add(item);
        }

        final sortedDates = grouped.keys.toList()
          ..sort((a, b) => b.compareTo(a));

        return RefreshIndicator(
          color: _primary,
          onRefresh: () async => _fetchHistory(),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            itemCount: sortedDates.length,
            itemBuilder: (ctx, i) {
              final tgl = sortedDates[i];
              final items = grouped[tgl]!;
              return _buildDateGroup(tgl, items);
            },
          ),
        );
      },
    );
  }

  // ─── DATE GROUP ──────────────────────────────────────────────────────────

  Widget _buildDateGroup(String tanggal, List<Map<String, dynamic>> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label tanggal
        Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 4),
          child: Text(
            _formatTanggalHeader(tanggal),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        // Card berisi semua log hari itu
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: items.asMap().entries.map((entry) {
              final isLast = entry.key == items.length - 1;
              return Column(
                children: [
                  _buildLogItem(entry.value),
                  if (!isLast)
                    const Divider(
                      height: 1,
                      indent: 60,
                      endIndent: 16,
                      color: Color(0xFFE5E7EB),
                    ),
                ],
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  // ─── LOG ITEM ────────────────────────────────────────────────────────────

  Widget _buildLogItem(Map<String, dynamic> log) {
    final kondisi = log['kondisi']?.toString() ?? 'Normal';
    final catatan = log['catatan']?.toString() ?? '';
    final jam = log['created_at']?.toString() ?? '';
    final performa = double.tryParse(log['performa']?.toString() ?? '0') ?? 0;
    final jamOp = double.tryParse(log['jam_operasional']?.toString() ?? '0') ?? 0;
    final jamTerputus = double.tryParse(log['jam_terputus']?.toString() ?? '0') ?? 0;

    final color = _kondisiColor(kondisi);
    final icon = _kondisiIcon(kondisi);

    // Badge label sesuai kondisi
    String badgeLabel = kondisi;
    Color badgeColor = color;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon status
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),

          // Konten tengah
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kondisi label
                Text(
                  kondisi,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                // Nama alat / catatan
                Text(
                  catatan.isNotEmpty
                      ? catatan
                      : (_selectedAlat?.namaAlat ?? 'Log'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                // Jam operasional & terputus
                Row(
                  children: [
                    Icon(Icons.access_time_rounded,
                        size: 12, color: Colors.grey[400]),
                    const SizedBox(width: 3),
                    Text(
                      '${jamOp.toStringAsFixed(0)} jam ops',
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFF94A3B8)),
                    ),
                    if (jamTerputus > 0) ...[
                      const SizedBox(width: 8),
                      Icon(Icons.pause_circle_outline_rounded,
                          size: 12, color: _orange),
                      const SizedBox(width: 3),
                      Text(
                        '${jamTerputus.toStringAsFixed(0)} jam terputus',
                        style: TextStyle(
                            fontSize: 11, color: _orange),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // Kanan: jam + badge
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 80),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatJam(jam),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: badgeColor.withOpacity(0.3), width: 1),
                  ),
                  child: Text(
                    badgeLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: badgeColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // Chevron
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 6),
            child: Icon(Icons.chevron_right_rounded,
                color: Colors.grey[300], size: 20),
          ),
        ],
      ),
    );
  }

  // ─── PICKERS ─────────────────────────────────────────────────────────────

  void _showAlatPicker() {
    final alatList = context.read<AlatProvider>().semuaAlat;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        expand: false,
        builder: (_, scrollCtrl) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle + judul (fixed, tidak ikut scroll)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Column(
                  children: [
                    Container(
                      width: 40, height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Pilih Alat',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              // List scrollable
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.only(bottom: 32),
                  children: [
                    // Opsi "Semua Alat"
                    ListTile(
                      leading: const Icon(Icons.devices_rounded, color: Color(0xFF1A3BB3)),
                      title: const Text('Semua Alat'),
                      trailing: _selectedAlat == null
                          ? const Icon(Icons.check_rounded, color: Color(0xFF1A3BB3))
                          : null,
                      onTap: () {
                        setState(() => _selectedAlat = null);
                        Navigator.pop(ctx);
                        // Fetch ulang untuk mode semua alat
                        _fetchHistory();
                      },
                    ),
                    const Divider(height: 1),
                    ...alatList.asMap().entries.map((entry) {
                      final alat = entry.value;
                      return Column(
                        children: [
                          ListTile(
                            leading: Icon(alat.icon, color: alat.statusColor),
                            title: Text(alat.namaAlat,
                                style: const TextStyle(fontSize: 14)),
                            subtitle: Text(alat.lokasi.namaLokasi,
                                style: const TextStyle(fontSize: 12)),
                            trailing: _selectedAlat?.idAlat == alat.idAlat
                                ? const Icon(Icons.check_rounded, color: Color(0xFF1A3BB3))
                                : null,
                            onTap: () {
                              setState(() => _selectedAlat = alat);
                              _fetchHistory();
                              Navigator.pop(ctx);
                            },
                          ),
                          if (entry.key < alatList.length - 1)
                            const Divider(height: 1, indent: 16),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showBulanPicker() {
    int tempBulan = _selectedBulan;
    int tempTahun = _selectedTahun;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => SafeArea(
          child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Pilih Periode',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              // Tahun selector
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [2024, 2025, 2026].map((y) {
                  final sel = tempTahun == y;
                  return GestureDetector(
                    onTap: () => setModal(() => tempTahun = y),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        color: sel
                            ? const Color(0xFF1A3BB3)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        y.toString(),
                        style: TextStyle(
                          color: sel ? Colors.white : const Color(0xFF64748B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              // Grid bulan
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2,
                children: List.generate(12, (i) {
                  final sel = tempBulan == i + 1;
                  return GestureDetector(
                    onTap: () => setModal(() => tempBulan = i + 1),
                    child: Container(
                      decoration: BoxDecoration(
                        color: sel
                            ? const Color(0xFF1A3BB3)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          _namaBulanPendek[i],
                          style: TextStyle(
                            color:
                                sel ? Colors.white : const Color(0xFF64748B),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _selectedBulan = tempBulan;
                      _selectedTahun = tempTahun;
                    });
                    _fetchHistory();
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A3BB3),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Terapkan',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
          ), // SingleChildScrollView
        ), // Container
        ), // SafeArea
      ),
    );
  }
}