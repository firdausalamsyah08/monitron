import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/notifikasi_provider.dart';
import '../../models/notifikasi_model.dart';

// ─── WARNA (sama persis dengan home_screen) ────────────────────────────────
const _kBlue      = Color(0xFF1A3BB3);
const _kBlueDark  = Color(0xFF142D8A);
const _kBlueMid   = Color(0xFF2251CC);
const _kBlueLight = Color(0xFF3D6BDF);
const _kBg        = Color(0xFFF0F3FA);
const _kCard      = Colors.white;

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _headerAnim;

  @override
  void initState() {
    super.initState();
    _headerAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    Future.microtask(() async {
      final provider = context.read<NotifikasiProvider>();
      await provider.fetchNotifikasi();
      await provider.markAllAsRead();
    });
  }

  @override
  void dispose() {
    _headerAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _kBg,
        body: Consumer<NotifikasiProvider>(
          builder: (context, provider, _) {
            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // ─── HEADER ──────────────────────────────────────────────
                SliverToBoxAdapter(
                  child: _NotifikasiHeader(
                    anim: _headerAnim,
                    totalNotif: provider.notifikasi.length,
                    unread: provider.unreadCount,
                  ),
                ),

                // ─── KONTEN ──────────────────────────────────────────────
                if (provider.isLoading)
                  const SliverFillRemaining(
                    child: _LoadingState(),
                  )
                else if (provider.errorMessage != null)
                  SliverFillRemaining(
                    child: _ErrorState(
                      message: provider.errorMessage!,
                      onRetry: provider.fetchNotifikasi,
                    ),
                  )
                else if (provider.notifikasi.isEmpty)
                  const SliverFillRemaining(
                    child: _EmptyState(),
                  )
                else ...[
                  // Label tanggal / section header
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                      child: Row(
                        children: [
                          Text(
                            'Semua Notifikasi',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.blueGrey[600],
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _kBlueMid.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${provider.notifikasi.length}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _kBlueMid,
                              ),
                            ),
                          ),
                          const Spacer(),
                          // Tombol refresh kecil
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              provider.fetchNotifikasi();
                            },
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: _kCard,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.06),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.refresh_rounded,
                                size: 16,
                                color: _kBlueMid,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // List notifikasi
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final notif = provider.notifikasi[index];
                          return _NotifCard(
                            notif: notif,
                            index: index,
                          );
                        },
                        childCount: provider.notifikasi.length,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

// ─── HEADER GRADIENT ─────────────────────────────────────────────────────────
class _NotifikasiHeader extends StatelessWidget {
  final AnimationController anim;
  final int totalNotif;
  final int unread;

  const _NotifikasiHeader({
    required this.anim,
    required this.totalNotif,
    required this.unread,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: anim,
      builder: (_, __) {
        final t = CurvedAnimation(parent: anim, curve: Curves.easeOut).value;
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_kBlueDark, _kBlue, _kBlueMid],
            ),
          ),
          child: Stack(
            children: [
              // Lingkaran dekoratif
              Positioned(
                top: -30,
                right: -30,
                child: Opacity(
                  opacity: 0.08,
                  child: Container(
                    width: 160,
                    height: 160,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -20,
                left: -20,
                child: Opacity(
                  opacity: 0.06,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              // Isi header (bukan Positioned.fill lagi -> Stack auto-size
              // mengikuti tinggi konten ini, tidak akan overflow)
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Baris atas: back button + judul
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.maybePop(context),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Opacity(
                            opacity: t,
                            child: const Text(
                              'Notifikasi',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // Stat row
                      Opacity(
                        opacity: t,
                        child: Transform.translate(
                          offset: Offset(0, 16 * (1 - t)),
                          child: Row(
                            children: [
                              _StatChip(
                                icon: Icons.notifications_active_rounded,
                                label: 'Total',
                                value: '$totalNotif',
                              ),
                              const SizedBox(width: 10),
                              if (unread > 0)
                                _StatChip(
                                  icon: Icons.mark_as_unread_rounded,
                                  label: 'Belum dibaca',
                                  value: '$unread',
                                  highlight: true,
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
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: highlight
            ? const Color(0xFFFF6B35)
            : Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── NOTIF CARD ───────────────────────────────────────────────────────────────
class _NotifCard extends StatelessWidget {
  final NotifikasiModel notif;
  final int index;

  const _NotifCard({required this.notif, required this.index});

  // Tentukan jenis notifikasi dari pesan
  _NotifType _detectType() {
    final pesan = notif.pesan.toLowerCase();
    if (pesan.contains('alat baru') ||
        pesan.contains('ditambahkan') ||
        pesan.contains('alat ditambah')) {
      return _NotifType.alatBaru;
    } else if (pesan.contains('rusak') || pesan.contains('kerusakan')) {
      return _NotifType.kerusakan;
    } else if (pesan.contains('selesai') || pesan.contains('diperbaiki')) {
      return _NotifType.selesai;
    } else if (pesan.contains('gangguan')) {
      return _NotifType.gangguan;
    }
    return _NotifType.umum;
  }

  @override
  Widget build(BuildContext context) {
    final type = _detectType();
    final isUnread = !notif.sudahDibaca;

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
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(16),
          border: isUnread
              ? Border.all(color: _kBlueMid.withOpacity(0.3), width: 1.5)
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isUnread ? 0.08 : 0.04),
              blurRadius: isUnread ? 12 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => HapticFeedback.lightImpact(),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Icon container
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          type.color.withOpacity(0.15),
                          type.color.withOpacity(0.25),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(type.icon, color: type.color, size: 22),
                  ),
                  const SizedBox(width: 12),

                  // Konten
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            // Label tipe
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: type.color.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                type.label,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: type.color,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                            const Spacer(),
                            // Dot unread
                            if (isUnread)
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: _kBlueMid,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),

                        // Pesan
                        Text(
                          notif.pesan,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isUnread
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: const Color(0xFF1A1A2E),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 6),

                        // Waktu
                        Row(
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              size: 11,
                              color: Colors.blueGrey[400],
                            ),
                            const SizedBox(width: 3),
                            Text(
                              notif.waktu,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.blueGrey[400],
                              ),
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
        ),
      ),
    );
  }
}

// ─── TIPE NOTIFIKASI ─────────────────────────────────────────────────────────
enum _NotifType { alatBaru, kerusakan, gangguan, selesai, umum }

extension _NotifTypeExt on _NotifType {
  IconData get icon {
    switch (this) {
      case _NotifType.alatBaru:
        return Icons.add_box_rounded;
      case _NotifType.kerusakan:
        return Icons.build_circle_rounded;
      case _NotifType.gangguan:
        return Icons.warning_amber_rounded;
      case _NotifType.selesai:
        return Icons.check_circle_rounded;
      case _NotifType.umum:
        return Icons.notifications_rounded;
    }
  }

  Color get color {
    switch (this) {
      case _NotifType.alatBaru:
        return const Color(0xFF0EA5E9); // sky blue
      case _NotifType.kerusakan:
        return const Color(0xFFEF4444); // red
      case _NotifType.gangguan:
        return const Color(0xFFF59E0B); // amber
      case _NotifType.selesai:
        return const Color(0xFF22C55E); // green
      case _NotifType.umum:
        return _kBlueMid;
    }
  }

  String get label {
    switch (this) {
      case _NotifType.alatBaru:
        return 'ALAT BARU';
      case _NotifType.kerusakan:
        return 'KERUSAKAN';
      case _NotifType.gangguan:
        return 'GANGGUAN';
      case _NotifType.selesai:
        return 'SELESAI';
      case _NotifType.umum:
        return 'NOTIFIKASI';
    }
  }
}

// ─── STATE WIDGETS ────────────────────────────────────────────────────────────
class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      itemCount: 5,
      itemBuilder: (_, i) => _ShimmerCard(index: i),
    );
  }
}

class _ShimmerCard extends StatefulWidget {
  final int index;
  const _ShimmerCard({required this.index});

  @override
  State<_ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<_ShimmerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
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
      builder: (_, __) {
        final opacity = 0.3 + 0.4 * _c.value;
        return Container(
          height: 80,
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: Colors.blueGrey.withOpacity(opacity * 0.3),
            borderRadius: BorderRadius.circular(16),
          ),
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: _kBlueMid.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_off_outlined,
              size: 42,
              color: _kBlueMid,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Belum ada notifikasi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Notifikasi alat baru & kerusakan\nakan muncul di sini',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.blueGrey[400],
              height: 1.5,
            ),
          ),
        ],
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
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                size: 38,
                color: Color(0xFFEF4444),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kBlueMid,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}