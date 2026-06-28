import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/log_provider.dart';
import '../../providers/alat_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/kerusakan_provider.dart';
import '../../models/alat_model.dart';
import 'scan_barcode_screen.dart';

// ─── WARNA ────────────────────────────────────────────────────────────────────
const _kBlue      = Color(0xFF1A3BB3);
const _kBlueDark  = Color(0xFF142D8A);
const _kBlueMid   = Color(0xFF2251CC);
const _kGreen     = Color(0xFF22C55E);
const _kOrange    = Color(0xFFF59E0B);
const _kRed       = Color(0xFFEF4444);
const _kBg        = Color(0xFFF0F3FA);
const _kText      = Color(0xFF1A1A2E);
const _kSub       = Color(0xFF64748B);

// ─── MAIN WIDGET ──────────────────────────────────────────────────────────────

class InputLogScreen extends StatefulWidget {
  final VoidCallback? onBack;
  const InputLogScreen({super.key, this.onBack});

  @override
  State<InputLogScreen> createState() => _InputLogScreenState();
}

class _InputLogScreenState extends State<InputLogScreen>
    with TickerProviderStateMixin {

  // ─── Controllers ────────────────────────────────────────────────────────────
  final _jamOperasionalCtrl = TextEditingController();
  final _catatanCtrl        = TextEditingController();
  final _detailLokasiCtrl   = TextEditingController();
  final _formKey            = GlobalKey<FormState>();
  final _scrollCtrl         = ScrollController();

  // ─── State ──────────────────────────────────────────────────────────────────
  AlatModel? _selectedAlat;
  DateTime   _selectedDate  = DateTime.now();
  String     _kondisi       = 'Normal';
  int        _catatanLength = 0;
  String?    _errorCatatan;
  bool       _alatExpanded  = false;

  // ─── Animation ──────────────────────────────────────────────────────────────
  late AnimationController _fadeCtrl;
  late AnimationController _kondisiCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<double>   _kondisiAnim;

  static const _bulan = [
    '', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
  ];

  @override
  void initState() {
    super.initState();

    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();

    _kondisiCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    _kondisiAnim =
        CurvedAnimation(parent: _kondisiCtrl, curve: Curves.easeOut);

    _catatanCtrl.addListener(() {
      if (mounted) setState(() => _catatanLength = _catatanCtrl.text.length);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AlatProvider>().fetchAlat();
    });
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _kondisiCtrl.dispose();
    _jamOperasionalCtrl.dispose();
    _catatanCtrl.dispose();
    _detailLokasiCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  // ─── Helpers ────────────────────────────────────────────────────────────────
  String get _tanggalFormatted {
    final d = _selectedDate;
    return '${d.day.toString().padLeft(2, '0')} ${_bulan[d.month]} ${d.year}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _kBlue,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: _kText,
          ),
          dialogBackgroundColor: Colors.white,
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  double _getJamByBandara(String kode) {
    switch (kode.toUpperCase()) {
      case 'CGK':
      case 'BDO':
      case 'HLP':
        return 24;
      case 'KJT':
        return 12;
      default:
        return 24;
    }
  }

  Future<void> _bukaScanBarcode() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const ScanBarcodeScreen()),
    );
    if (result == null || !mounted) return;

    final idAlat = result['id_alat'];
    final provider = context.read<AlatProvider>();
    AlatModel? matched;
    try {
      matched = provider.semuaAlat.firstWhere((a) => a.idAlat == idAlat);
    } catch (_) {}

    if (matched != null) {
      setState(() {
        _selectedAlat = matched;
        _alatExpanded = false;
      });
      _jamOperasionalCtrl.text =
          _getJamByBandara(matched!.lokasi.bandara.kodeBandara).toInt().toString();
    } else {
      _showSnack(
          'Alat ditemukan: ${result['nama_alat']}, tapi tidak ada di daftarmu.',
          isError: true);
    }
  }

  void _onAlatSelected(AlatModel? alat) {
    setState(() {
      _selectedAlat = alat;
      _alatExpanded = false;
    });
    if (alat != null) {
      _jamOperasionalCtrl.text =
          _getJamByBandara(alat.lokasi.bandara.kodeBandara).toInt().toString();
    }
  }

  void _setKondisi(String k) {
    HapticFeedback.selectionClick();
    setState(() => _kondisi = k);
    if (k != 'Normal') {
      _kondisiCtrl.forward(from: 0);
    } else {
      _kondisiCtrl.reverse();
      setState(() => _errorCatatan = null);
    }
  }

  // ─── Simpan ─────────────────────────────────────────────────────────────────
  Future<void> _simpan() async {
    bool valid = true;
    setState(() {
      if (_kondisi != 'Normal' && _catatanCtrl.text.trim().isEmpty) {
        _errorCatatan = 'Wajib diisi untuk kondisi $_kondisi';
        valid = false;
      } else {
        _errorCatatan = null;
      }
    });

    if (!valid) return;
    if (_selectedAlat == null) {
      _showSnack('Pilih alat terlebih dahulu', isError: true);
      return;
    }

    final jamOps =
        double.tryParse(_jamOperasionalCtrl.text.trim()) ?? 0;

    final success = await context.read<LogProvider>().simpanLog(
          idAlat: _selectedAlat!.idAlat,
          tanggal: _selectedDate,
          jamOperasional: jamOps,
          kondisi: _kondisi,
          catatan: _catatanCtrl.text,
          detailLokasi: _detailLokasiCtrl.text,
          historyProvider: context.read<HistoryProvider>(),
          alatProvider: context.read<AlatProvider>(),
        );

    if (!mounted) return;

    if (success) {
      if (_kondisi != 'Normal') {
        final tanggalStr =
            '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';
        await context.read<KerusakanProvider>().tambahKerusakan(
              idAlat: _selectedAlat!.idAlat,
              namaPeralatan: _selectedAlat!.namaAlat,
              kategoriKerusakan: _kondisi,
              bagianKerusakan: _catatanCtrl.text.trim(),
              tindakan: _kondisi == 'Rusak' ? 'Perbaikan' : 'Dalam Penanganan',
              tanggalKerusakan: tanggalStr,
              jamTerputus: 0,
              keterangan: _detailLokasiCtrl.text,
            );
      }
      final performa = context.read<LogProvider>().lastPerforma;
      _showSuccessDialog(performa);
    } else {
      final err = context.read<LogProvider>().error;
      _showSnack(err ?? 'Gagal menyimpan data', isError: true);
    }
  }

  void _resetForm() {
    setState(() {
      _selectedAlat = null;
      _selectedDate = DateTime.now();
      _kondisi = 'Normal';
      _errorCatatan = null;
      _alatExpanded = false;
    });
    _jamOperasionalCtrl.clear();
    _catatanCtrl.clear();
    _detailLokasiCtrl.clear();
    _kondisiCtrl.reverse();
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: Colors.white,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(msg,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          ),
        ]),
        backgroundColor: isError ? _kRed : _kGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showSuccessDialog(String? performa) {
    final namaAlat = context.read<LogProvider>().lastAlatName ?? '';
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Animasi ikon sukses
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  gradient: RadialGradient(colors: [
                    _kGreen.withOpacity(0.15),
                    _kGreen.withOpacity(0.05),
                  ]),
                  shape: BoxShape.circle,
                  border: Border.all(color: _kGreen.withOpacity(0.3), width: 2),
                ),
                child: const Icon(Icons.check_rounded, color: _kGreen, size: 42),
              ),
              const SizedBox(height: 20),
              const Text(
                'Log Tersimpan!',
                style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800, color: _kText),
              ),
              const SizedBox(height: 8),
              Text(
                namaAlat,
                style: const TextStyle(fontSize: 13, color: _kSub),
                textAlign: TextAlign.center,
              ),
              if (performa != null) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _kBlue.withOpacity(0.07),
                        _kBlue.withOpacity(0.03),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _kBlue.withOpacity(0.12)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: _kBlue.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.speed_rounded,
                            color: _kBlue, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Performa Alat',
                              style: TextStyle(fontSize: 11, color: _kSub)),
                          Text(
                            performa,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: _kBlue,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _resetForm();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Selesai',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack?.call();
      },
      child: Scaffold(
        backgroundColor: _kBg,
        body: FadeTransition(
          opacity: _fadeAnim,
          child: CustomScrollView(
            controller: _scrollCtrl,
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildAppBar(),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const SizedBox(height: 16),
                    // ── Step 1: Pilih Alat ──
                    _StepLabel(number: '1', label: 'Pilih Perangkat'),
                    const SizedBox(height: 10),
                    _buildAlatSelector(),
                    const SizedBox(height: 20),
                    // ── Step 2: Waktu & Lokasi ──
                    _StepLabel(number: '2', label: 'Waktu & Lokasi'),
                    const SizedBox(height: 10),
                    _buildWaktuLokasiCard(),
                    const SizedBox(height: 20),
                    // ── Step 3: Kondisi ──
                    _StepLabel(number: '3', label: 'Kondisi Alat'),
                    const SizedBox(height: 10),
                    _buildKondisiSection(),
                    // Catatan muncul animasi kalau kondisi bukan Normal
                    _buildCatatanAnimated(),
                    const SizedBox(height: 28),
                    _buildSimpanButton(),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── App Bar ────────────────────────────────────────────────────────────────
  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 140,
      floating: false,
      pinned: true,
      backgroundColor: _kBlueDark,
      foregroundColor: Colors.white,
      elevation: 0,
      automaticallyImplyLeading: false,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      leading: IconButton(
        icon: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 16),
        ),
        onPressed: () => widget.onBack?.call(),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: GestureDetector(
            onTap: _bukaScanBarcode,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withOpacity(0.25)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.qr_code_scanner_rounded,
                      color: Colors.white, size: 18),
                  SizedBox(width: 6),
                  Text('Scan',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.fromLTRB(64, 0, 16, 56),
        title: const Text(
          'Input Log Harian',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_kBlueDark, _kBlueMid],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  stops: [0.0, 1.0],
                ),
              ),
            ),
            // Dekoratif pattern
            Positioned(
              top: -30, right: -30,
              child: Container(
                width: 160, height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.05),
                ),
              ),
            ),
            Positioned(
              bottom: 20, right: 60,
              child: Container(
                width: 70, height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.04),
                ),
              ),
            ),
            // Subtitle di bagian bawah
            Positioned(
              bottom: 22, left: 64,
              child: Text(
                'Catat performa perangkat hari ini',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.65),
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(20),
        child: Container(
          height: 20,
          decoration: const BoxDecoration(
            color: _kBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
        ),
      ),
    );
  }

  // ─── Pilih Alat ─────────────────────────────────────────────────────────────
  Widget _buildAlatSelector() {
    return Consumer<AlatProvider>(
      builder: (ctx, provider, _) {
        final isLoading = provider.isLoading;
        final list = provider.semuaAlat;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: _kBlue.withOpacity(0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Alat yang dipilih / placeholder
              GestureDetector(
                onTap: isLoading
                    ? null
                    : () => setState(() => _alatExpanded = !_alatExpanded),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      // Icon alat
                      Container(
                        width: 48, height: 48,
                        decoration: BoxDecoration(
                          color: _selectedAlat != null
                              ? _kBlue.withOpacity(0.10)
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          _selectedAlat?.icon ?? Icons.devices_rounded,
                          color: _selectedAlat != null
                              ? _kBlue
                              : Colors.grey.shade400,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _selectedAlat != null
                                  ? _selectedAlat!.namaAlat
                                  : isLoading
                                      ? 'Memuat data alat...'
                                      : 'Pilih Alat',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _selectedAlat != null
                                    ? _kText
                                    : Colors.grey.shade400,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (_selectedAlat != null) ...[
                              const SizedBox(height: 3),
                              Text(
                                _selectedAlat!.merek.isNotEmpty
                                    ? _selectedAlat!.merek
                                    : _selectedAlat!.kategori.namaKategori,
                                style: const TextStyle(
                                    fontSize: 11, color: _kSub),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (isLoading)
                        const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: _kBlue),
                        )
                      else
                        AnimatedRotation(
                          turns: _alatExpanded ? 0.5 : 0,
                          duration: const Duration(milliseconds: 250),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: _alatExpanded ? _kBlue : Colors.grey.shade400,
                            size: 24,
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Badge status kondisi terakhir
              if (_selectedAlat != null &&
                  _selectedAlat!.kondisiTerakhir.isNotEmpty)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _selectedAlat!.statusColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _selectedAlat!.statusColor.withOpacity(0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7, height: 7,
                        decoration: BoxDecoration(
                          color: _selectedAlat!.statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Kondisi terakhir: ${_selectedAlat!.statusLabel}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _selectedAlat!.statusColor,
                        ),
                      ),
                    ],
                  ),
                ),

              // Dropdown list alat
              AnimatedCrossFade(
                firstChild: const SizedBox(width: double.infinity),
                secondChild: Container(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Colors.grey.shade100),
                    ),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: list.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: Text(
                                'Tidak ada alat tersedia',
                                style: TextStyle(
                                    color: Colors.grey.shade400,
                                    fontSize: 13),
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            shrinkWrap: true,
                            itemCount: list.length,
                            separatorBuilder: (_, __) => Divider(
                              height: 1,
                              indent: 60,
                              color: Colors.grey.shade100,
                            ),
                            itemBuilder: (_, i) {
                              final alat = list[i];
                              final isSelected =
                                  _selectedAlat?.idAlat == alat.idAlat;
                              return InkWell(
                                onTap: () => _onAlatSelected(alat),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36, height: 36,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? _kBlue.withOpacity(0.10)
                                              : Colors.grey.shade50,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Icon(alat.icon,
                                            color: isSelected
                                                ? _kBlue
                                                : Colors.grey.shade400,
                                            size: 18),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              alat.namaAlat,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: isSelected
                                                    ? _kBlue
                                                    : _kText,
                                              ),
                                            ),
                                            Text(
                                              alat.lokasi.namaLokasi,
                                              style: const TextStyle(
                                                  fontSize: 11,
                                                  color: _kSub),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isSelected)
                                        const Icon(Icons.check_circle_rounded,
                                            color: _kBlue, size: 18),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ),
                crossFadeState: _alatExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 250),
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── Waktu & Lokasi ─────────────────────────────────────────────────────────
  Widget _buildWaktuLokasiCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _kBlue.withOpacity(0.07),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Tanggal
          InkWell(
            onTap: _pickDate,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: _kBlue.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.calendar_today_rounded,
                        color: _kBlue, size: 19),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Tanggal',
                            style: TextStyle(fontSize: 11, color: _kSub)),
                        const SizedBox(height: 2),
                        Text(
                          _tanggalFormatted,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _kText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.edit_rounded,
                      size: 16, color: Colors.grey.shade400),
                ],
              ),
            ),
          ),

          Divider(height: 1, color: Colors.grey.shade100),

          // Jam Operasional (read-only)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: _kOrange.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.access_time_rounded,
                      color: _kOrange, size: 19),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Jam Operasional',
                          style: TextStyle(fontSize: 11, color: _kSub)),
                      const SizedBox(height: 2),
                      Text(
                        _jamOperasionalCtrl.text.isEmpty
                            ? 'Otomatis dari bandara'
                            : '${_jamOperasionalCtrl.text} jam / hari',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _jamOperasionalCtrl.text.isEmpty
                              ? Colors.grey.shade400
                              : _kText,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_selectedAlat != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _kOrange.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _selectedAlat!.lokasi.bandara.kodeBandara,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _kOrange,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          Divider(height: 1, color: Colors.grey.shade100),

          // Lokasi dari alat
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C3AED).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.location_on_rounded,
                      color: Color(0xFF7C3AED), size: 19),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Lokasi',
                          style: TextStyle(fontSize: 11, color: _kSub)),
                      const SizedBox(height: 2),
                      Text(
                        _selectedAlat != null
                            ? _selectedAlat!.lokasi.namaLokasi
                            : 'Otomatis dari alat',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _selectedAlat != null
                              ? _kText
                              : Colors.grey.shade400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Divider(height: 1, color: Colors.grey.shade100),

          // Detail Lokasi (editable)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.place_outlined,
                      color: Colors.grey.shade400, size: 19),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Detail Lokasi',
                          style: TextStyle(fontSize: 11, color: _kSub)),
                      const SizedBox(height: 4),
                      TextField(
                        controller: _detailLokasiCtrl,
                        maxLines: 2,
                        maxLength: 100,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _kText,
                          height: 1.4,
                        ),
                        decoration: InputDecoration(
                          hintText: 'cth: Gate A3, Ruang Server Lt.2',
                          hintStyle: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 13,
                              fontWeight: FontWeight.w400),
                          border: InputBorder.none,
                          isDense: true,
                          counterText: '',
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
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

  // ─── Kondisi Section ────────────────────────────────────────────────────────
  Widget _buildKondisiSection() {
    return Row(
      children: [
        _KondisiPill(
          label: 'Normal',
          icon: Icons.check_circle_rounded,
          color: _kGreen,
          selected: _kondisi == 'Normal',
          onTap: () => _setKondisi('Normal'),
        ),
        const SizedBox(width: 10),
        _KondisiPill(
          label: 'Gangguan',
          icon: Icons.warning_amber_rounded,
          color: _kOrange,
          selected: _kondisi == 'Gangguan',
          onTap: () => _setKondisi('Gangguan'),
        ),
        const SizedBox(width: 10),
        _KondisiPill(
          label: 'Rusak',
          icon: Icons.cancel_rounded,
          color: _kRed,
          selected: _kondisi == 'Rusak',
          onTap: () => _setKondisi('Rusak'),
        ),
      ],
    );
  }

  // ─── Catatan Animated ────────────────────────────────────────────────────────
  Widget _buildCatatanAnimated() {
    final isWajib = _kondisi != 'Normal';
    final kondisiColor = _kondisi == 'Rusak' ? _kRed : _kOrange;

    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      child: isWajib
          ? Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Banner peringatan
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: kondisiColor.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: kondisiColor.withOpacity(0.25)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _kondisi == 'Rusak'
                              ? Icons.report_problem_rounded
                              : Icons.info_outline_rounded,
                          color: kondisiColor,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _kondisi == 'Rusak'
                                ? 'Laporan kerusakan akan otomatis dibuat'
                                : 'Gangguan akan masuk ke daftar kerusakan',
                            style: TextStyle(
                              fontSize: 12,
                              color: kondisiColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Field catatan
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _errorCatatan != null
                            ? _kRed
                            : Colors.transparent,
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _kBlue.withOpacity(0.07),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                          child: Row(
                            children: [
                              Container(
                                width: 40, height: 40,
                                decoration: BoxDecoration(
                                  color: kondisiColor.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(Icons.edit_note_rounded,
                                    color: kondisiColor, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Keterangan $_kondisi',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: _kText,
                                    ),
                                  ),
                                  Text(
                                    'Wajib diisi',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: kondisiColor,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                          child: TextFormField(
                            controller: _catatanCtrl,
                            maxLines: 4,
                            maxLength: 100,
                            onChanged: (val) {
                              if (_errorCatatan != null &&
                                  val.trim().isNotEmpty) {
                                setState(() => _errorCatatan = null);
                              }
                            },
                            decoration: InputDecoration(
                              hintText:
                                  'Jelaskan bagian yang mengalami $_kondisi...',
                              hintStyle: TextStyle(
                                  color: Colors.grey.shade400, fontSize: 13),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                    color: Colors.grey.shade200),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                    color: Colors.grey.shade200),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                    color: kondisiColor, width: 1.5),
                              ),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              contentPadding: const EdgeInsets.all(13),
                              counterText: '',
                            ),
                            style: const TextStyle(
                                fontSize: 13,
                                color: _kText,
                                height: 1.5),
                          ),
                        ),
                        if (_errorCatatan != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline,
                                    color: _kRed, size: 13),
                                const SizedBox(width: 4),
                                Text(
                                  _errorCatatan!,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: _kRed,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              '$_catatanLength/100',
                              style: const TextStyle(
                                  fontSize: 11, color: _kSub),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  // ─── Simpan Button ──────────────────────────────────────────────────────────
  Widget _buildSimpanButton() {
    return Consumer<LogProvider>(
      builder: (ctx, logProvider, _) {
        final isReady = _selectedAlat != null && !logProvider.isLoading;
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: isReady
                  ? [_kBlueDark, _kBlueMid]
                  : [Colors.grey.shade300, Colors.grey.shade300],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            boxShadow: isReady
                ? [
                    BoxShadow(
                      color: _kBlue.withOpacity(0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : [],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: isReady ? _simpan : null,
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 56,
                child: Center(
                  child: logProvider.isLoading
                      ? const SizedBox(
                          width: 22, height: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.save_rounded,
                              color: isReady
                                  ? Colors.white
                                  : Colors.grey.shade500,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'SIMPAN LOG',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                                color: isReady
                                    ? Colors.white
                                    : Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─── STEP LABEL ───────────────────────────────────────────────────────────────

class _StepLabel extends StatelessWidget {
  final String number;
  final String label;
  const _StepLabel({required this.number, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 24, height: 24,
          decoration: const BoxDecoration(
            color: _kBlue,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _kText,
          ),
        ),
      ],
    );
  }
}

// ─── KONDISI PILL ─────────────────────────────────────────────────────────────

class _KondisiPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _KondisiPill({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: selected ? color : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? color : Colors.grey.shade200,
              width: selected ? 0 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: color.withOpacity(0.30),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    )
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    )
                  ],
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: selected ? Colors.white : Colors.grey.shade400,
                size: 24,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : Colors.grey.shade400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}