import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../injection_container.dart' as di;
import '../../models/skin_analysis.dart';
import '../../services/local_storage_service.dart';
import '../result_page.dart';
import 'package:provider/provider.dart';
import '../../providers/monitoring_provider.dart';

class ScanHistoryPage extends StatefulWidget {
  const ScanHistoryPage({super.key});

  @override
  State<ScanHistoryPage> createState() => _ScanHistoryPageState();
}

const List<String> _filterKategori = ['Semua', 'Tidak Ada Jerawat', 'Ringan', 'Sedang', 'Parah', 'Sangat Parah'];

class _ScanHistoryPageState extends State<ScanHistoryPage> {
  late final LocalStorageService _storage;
  List<SkinAnalysisResult> _riwayat = [];
  bool _sedangMemuat = true;
  String _filterAktif = 'Semua';
  bool _urutkanTerbaru = true;

  @override
  void initState() {
    super.initState();
    try {
      _storage = di.sl<LocalStorageService>();
    } catch (_) {
      _storage = LocalStorageService();
    }
    _muatRiwayat();
  }

  Future<void> _muatRiwayat() async {
    setState(() => _sedangMemuat = true);
    try {
      final data = await _storage.getHistory();
      if (!mounted) return;
      setState(() {
        _riwayat = data;
        _sedangMemuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _sedangMemuat = false);
    }
  }

  Future<void> _hapusSemuaRiwayat() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Hapus Semua Riwayat?", style: AppTypography.heading3),
        content: const Text("Semua data riwayat scan akan dihapus permanen. Lanjutkan?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Batal", style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Hapus Semua", style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (konfirmasi == true) {
      if (!mounted) return;
      await context.read<MonitoringProvider>().clearHistory();
      if (!mounted) return;
      setState(() {
        _riwayat.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Semua riwayat berhasil dihapus.")),
      );
    }
  }

  void _hapusRiwayatItem(String id) async {
    await context.read<MonitoringProvider>().deleteHistory(id);
    if (!mounted) return;
    setState(() {
      _riwayat.removeWhere((item) => item.id == id);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Riwayat berhasil dihapus.")),
    );
  }

  List<SkinAnalysisResult> get _riwayatTertampil {
    var hasil = _filterAktif == 'Semua'
        ? List<SkinAnalysisResult>.from(_riwayat)
        : _riwayat.where((r) => r.status == _filterAktif).toList();

    hasil.sort((a, b) => _urutkanTerbaru
        ? b.createdAt.compareTo(a.createdAt)
        : a.createdAt.compareTo(b.createdAt));
    return hasil;
  }

  @override
  Widget build(BuildContext context) {
    final daftar = _riwayatTertampil;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text("Riwayat Scan", style: AppTypography.heading2),
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: true,
        actions: [
          if (_riwayat.isNotEmpty)
            IconButton(
              tooltip: 'Hapus Semua',
              icon: const Icon(Icons.delete_sweep, color: AppColors.error),
              onPressed: _hapusSemuaRiwayat,
            ),
          IconButton(
            tooltip: _urutkanTerbaru ? 'Terbaru dulu' : 'Terlama dulu',
            icon: Icon(_urutkanTerbaru ? Icons.arrow_downward : Icons.arrow_upward),
            onPressed: () => setState(() => _urutkanTerbaru = !_urutkanTerbaru),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _muatRiwayat,
        child: Column(
          children: [
            _buildFilterChips(),
            Expanded(
              child: _sedangMemuat
                  ? const Center(child: CircularProgressIndicator())
                  : daftar.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
                          itemCount: daftar.length,
                          itemBuilder: (context, index) => _buildRiwayatCard(daftar[index]),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SizedBox(
      height: 44.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
        itemCount: _filterKategori.length,
        separatorBuilder: (context, index) => SizedBox(width: 8.w),
        itemBuilder: (context, i) {
          final label = _filterKategori[i];
          final aktif = _filterAktif == label;
          return ChoiceChip(
            label: Text(label, style: AppTypography.bodySmall.copyWith(color: aktif ? Colors.white : AppColors.textPrimary)),
            selected: aktif,
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.surfaceMuted,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.r),
              side: BorderSide(color: aktif ? AppColors.primary : Colors.transparent),
            ),
            onSelected: (_) => setState(() => _filterAktif = label),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    final adaFilter = _filterAktif != 'Semua';
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history_toggle_off, size: 64.sp, color: Colors.grey[350]),
            SizedBox(height: 16.h),
            Text(
              adaFilter ? 'Belum ada riwayat kategori "$_filterAktif"' : 'Belum ada riwayat scan',
              style: AppTypography.heading3.copyWith(color: Colors.grey[700]),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 6.h),
            Text(
              adaFilter
                  ? 'Coba pilih kategori lain atau lakukan pemindaian baru.'
                  : 'Hasil pemindaian kulitmu akan muncul di sini.',
              style: AppTypography.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRiwayatCard(SkinAnalysisResult item) {
    final warna = _warnaDariStatus(item.status);
    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(14.r),
        ),
        alignment: Alignment.centerRight,
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text("Hapus Riwayat?", style: AppTypography.heading3),
            content: const Text("Data ini akan dihapus secara permanen."),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Batal", style: TextStyle(color: Colors.grey)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("Hapus", style: TextStyle(color: AppColors.error)),
              ),
            ],
          ),
        );
      },
      onDismissed: (direction) {
        _hapusRiwayatItem(item.id);
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        decoration: AppStyles.surfaceCard(radius: 14.r),
        child: ListTile(
          contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          leading: Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(color: warna.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(Icons.face_retouching_natural, color: warna),
          ),
          title: Text(
            DateFormat('d MMM yyyy, HH:mm').format(item.createdAt),
            style: AppTypography.heading3,
          ),
          subtitle: Padding(
            padding: EdgeInsets.only(top: 4.h),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: warna.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(item.status,
                      style: AppTypography.caption.copyWith(color: warna, fontWeight: FontWeight.bold)),
                ),
                SizedBox(width: 8.w),
                Text('Skor ${item.overallScore}/32', style: AppTypography.bodySmall),
              ],
            ),
          ),
          trailing: Icon(Icons.arrow_forward_ios, size: 14.sp, color: Colors.grey[400]),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ResultPage(result: item)),
            );
          },
        ),
      ),
    );
  }

  Color _warnaDariStatus(String status) {
    switch (status) {
      case 'Tidak Ada Jerawat':
        return AppColors.success;
      case 'Ringan':
        return AppColors.secondary;
      case 'Sedang':
        return AppColors.accentOrange;
      case 'Parah':
        return const Color(0xFFE07A00);
      case 'Sangat Parah':
        return AppColors.error;
      default:
        return Colors.grey;
    }
  }
}
