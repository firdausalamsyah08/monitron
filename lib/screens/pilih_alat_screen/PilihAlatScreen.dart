import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/alat_provider.dart';
import '../../models/alat_model.dart';

class PilihAlatScreen extends StatefulWidget {
  const PilihAlatScreen({super.key});

  @override
  State<PilihAlatScreen> createState() => _PilihAlatScreenState();
}

class _PilihAlatScreenState extends State<PilihAlatScreen> {
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() =>
        Provider.of<AlatProvider>(context, listen: false).fetchAlat());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A3A6B),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Pilih Alat',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Container(
            color: const Color(0xFF1A3A6B),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Cari alat...',
                hintStyle: const TextStyle(color: Colors.white60),
                prefixIcon: const Icon(Icons.search, color: Colors.white60),
                filled: true,
                fillColor: Colors.white.withOpacity(0.15),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // List alat
          Expanded(
            child: Consumer<AlatProvider>(
              builder: (context, alatProv, _) {
                if (alatProv.isLoading) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF1A3A6B),
                    ),
                  );
                }

                if (alatProv.error != null) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline,
                            color: Colors.red, size: 48),
                        const SizedBox(height: 12),
                        Text(alatProv.error!,
                            style: const TextStyle(color: Colors.grey)),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: alatProv.fetchAlat,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  );
                }

                final filtered = alatProv.alat.where((a) {
                  final q = _searchQuery.toLowerCase();
                  return a.namaAlat.toLowerCase().contains(q) ||
                      a.namaLokasi.toLowerCase().contains(q);
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text('Tidak ada alat ditemukan',
                        style: TextStyle(color: Colors.grey)),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final alat = filtered[index];
                    return _AlatCard(
                      alat: alat,
                      onTap: () {
                        // Navigasi ke input log, kirim data alat
                        Navigator.pushNamed(
                          context,
                          '/input_log',
                          arguments: alat,
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AlatCard extends StatelessWidget {
  final AlatModel alat;
  final VoidCallback onTap;

  const _AlatCard({required this.alat, required this.onTap});

  IconData _getIcon(String namaAlat) {
    final nama = namaAlat.toLowerCase();
    if (nama.contains('x-ray') || nama.contains('xray')) return Icons.document_scanner;
    if (nama.contains('cctv')) return Icons.videocam;
    if (nama.contains('metal') || nama.contains('walk')) return Icons.sensors;
    if (nama.contains('hvac')) return Icons.air;
    return Icons.devices;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1A3A6B).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _getIcon(alat.namaAlat),
                color: const Color(0xFF1A3A6B),
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alat.namaAlat,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Color(0xFF1A3A6B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Lokasi: ${alat.namaLokasi}',
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  if (alat.merek != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      alat.merek!,
                      style:
                          const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}