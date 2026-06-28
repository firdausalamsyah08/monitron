import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/notifikasi_provider.dart';

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final provider = context.read<NotifikasiProvider>();
      await provider.fetchNotifikasi();
      await provider.markAllAsRead(); // ← badge merah hilang otomatis saat buka halaman ini
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        backgroundColor: const Color(0xFF1A3A6B),
        foregroundColor: Colors.white,
      ),
      body: Consumer<NotifikasiProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(provider.errorMessage!,
                      style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => provider.fetchNotifikasi(),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            );
          }

          if (provider.notifikasi.isEmpty) {
            return const Center(child: Text('Tidak ada notifikasi'));
          }

          return RefreshIndicator(
            onRefresh: () => provider.fetchNotifikasi(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: provider.notifikasi.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final notif = provider.notifikasi[index];
                return Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFF1A3A6B),
                      child: Icon(Icons.notifications,
                          color: Colors.white, size: 20),
                    ),
                    title: Text(
                      'Notifikasi Alat',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(notif.pesan),
                        const SizedBox(height: 4),
                        Text(
                          notif.waktu,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}