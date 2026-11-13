import 'package:flutter/material.dart';

void main() {
  runApp(const TabungKuApp());
}

class TabungKuApp extends StatelessWidget {
  const TabungKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TabungKu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7F1),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B52),
          surface: const Color(0xFFF5F7F1),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF5F7F1),
          foregroundColor: Color(0xFF18352B),
          surfaceTintColor: Colors.transparent,
        ),
        fontFamily: 'Roboto',
      ),
      home: const RingkasanPage(),
    );
  }
}

class RingkasanPage extends StatelessWidget {
  const RingkasanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // AppBar menampilkan judul halaman dan satu ikon notifikasi.
      appBar: AppBar(
        title: const Text(
          'Ringkasan Tabungan',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            tooltip: 'Notifikasi',
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      // SingleChildScrollView menjaga semua bagian tetap bisa diakses di layar pendek.
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        // Konten dipusatkan dan dibatasi lebarnya agar nyaman pada tablet.
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            // Column menyusun sapaan, ringkasan, aksi, dan transaksi dari atas.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Sapaan singkat sebagai pembuka halaman.
                const Text(
                  'Halo, Muhamad Dika Ramadhan!',
                  style: TextStyle(
                    color: Color(0xFF18352B),
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Yuk, cek perkembangan tabunganmu.',
                  style: TextStyle(
                    color: Colors.blueGrey.shade600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 22),
                // Card merangkum nama tabungan, saldo, dan target.
                const _KartuTabungan(),
                const SizedBox(height: 24),
                // Tiga aksi utama diletakkan sejajar dalam satu baris.
                const _AksiRingkas(),
                const SizedBox(height: 28),
                // Baris judul memisahkan nama bagian dan tautan lihat semua.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Transaksi Terakhir',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFF18352B),
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {},
                      child: const Text('Lihat semua'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Setiap transaksi menampilkan judul, tanggal, dan nominal.
                const _TransaksiTile(
                  icon: Icons.savings_outlined,
                  warna: Color(0xFF176B52),
                  judul: 'Menabung rutin',
                  tanggal: '12 Mei 2025',
                  nominal: '+ Rp 500.000',
                  pemasukan: true,
                ),
                const SizedBox(height: 10),
                const _TransaksiTile(
                  icon: Icons.shopping_bag_outlined,
                  warna: Color(0xFFE99B38),
                  judul: 'Belanja bulanan',
                  tanggal: '10 Mei 2025',
                  nominal: '- Rp 150.000',
                ),
                const SizedBox(height: 10),
                const _TransaksiTile(
                  icon: Icons.account_balance_wallet_outlined,
                  warna: Color(0xFF4F83CC),
                  judul: 'Transfer masuk',
                  tanggal: '8 Mei 2025',
                  nominal: '+ Rp 300.000',
                  pemasukan: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KartuTabungan extends StatelessWidget {
  const _KartuTabungan();

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 3,
      shadowColor: const Color(0xFF176B52).withValues(alpha: 0.18),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      // Container di dalam Card memberi latar gradasi pada ringkasan saldo.
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF176B52), Color(0xFF124C3D)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        // Column menata nama tabungan, saldo, dan kemajuan target.
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row menempatkan nama tabungan dan ikon opsi sejajar.
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Dana Liburan',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  Icons.more_horiz_rounded,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'TOTAL SALDO',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 5),
            // FittedBox mengecilkan saldo bila ruang horizontal terbatas.
            const FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'Rp 2.450.000',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 22),
            // Baris ini memasangkan label progress dan angka persentasenya.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Progress target',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
                ),
                const Text(
                  '49%',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            // Indikator dan teks target memperjelas kemajuan tabungan.
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: const LinearProgressIndicator(
                value: 0.49,
                minHeight: 8,
                backgroundColor: Color(0x6678A895),
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFFCF70)),
              ),
            ),
            const SizedBox(height: 9),
            Text(
              'Target Rp 5.000.000',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AksiRingkas extends StatelessWidget {
  const _AksiRingkas();

  @override
  Widget build(BuildContext context) {
    // Row membagi lebar yang tersedia secara merata untuk tiga aksi.
    return Row(
      children: const [
        Expanded(
          child: _AksiTile(
            icon: Icons.add_rounded,
            label: 'Menabung',
            warna: Color(0xFF176B52),
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: _AksiTile(
            icon: Icons.south_west_rounded,
            label: 'Tarik',
            warna: Color(0xFFE99B38),
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: _AksiTile(
            icon: Icons.receipt_long_outlined,
            label: 'Riwayat',
            warna: Color(0xFF4F83CC),
          ),
        ),
      ],
    );
  }
}

class _AksiTile extends StatelessWidget {
  const _AksiTile({
    required this.icon,
    required this.label,
    required this.warna,
  });

  final IconData icon;
  final String label;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    // Container memberi latar, sudut membulat, dan jarak untuk setiap aksi.
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE9EEE8)),
      ),
      // Column menumpuk ikon di atas label aksi.
      child: Column(
        children: [
          Icon(icon, color: warna, size: 23),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF18352B),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransaksiTile extends StatelessWidget {
  const _TransaksiTile({
    required this.icon,
    required this.warna,
    required this.judul,
    required this.tanggal,
    required this.nominal,
    this.pemasukan = false,
  });

  final IconData icon;
  final Color warna;
  final String judul;
  final String tanggal;
  final String nominal;
  final bool pemasukan;

  @override
  Widget build(BuildContext context) {
    // Container membentuk kartu putih untuk satu baris transaksi.
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE9EEE8)),
      ),
      // Row menjaga ikon, detail, dan nominal transaksi tetap sejajar.
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: warna, size: 22),
          ),
          const SizedBox(width: 12),
          // Expanded menyediakan ruang fleksibel bagi judul dan tanggal.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF18352B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tanggal,
                  style: TextStyle(
                    color: Colors.blueGrey.shade500,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            nominal,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: pemasukan
                  ? const Color(0xFF176B52)
                  : const Color(0xFF18352B),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
