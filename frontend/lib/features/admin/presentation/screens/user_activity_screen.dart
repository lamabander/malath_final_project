import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════════════════
//  الشاشة الرئيسية — مراجعة أنشطة المستخدم
// ═══════════════════════════════════════════════════════════════
class UserActivityScreen extends StatefulWidget {
  const UserActivityScreen({super.key});

  @override
  State<UserActivityScreen> createState() => _CasesActivityPageState();
}

class _CasesActivityPageState extends State<UserActivityScreen> {
  static const Color _primary = Color(0xFF4C5494);
  final supabase = Supabase.instance.client;

  bool _isLoading = true;

  int _totalCases = 0;
  int _openCases = 0;
  int _closedCases = 0;

  int _peakHour = 0;
  int _peakCount = 0;
  List<_HourBar> _hourBars = [];

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      setState(() => _isLoading = true);

      final response = await supabase
          .from('cases')
          .select('created_at, status');

      final cases = List<Map<String, dynamic>>.from(response);

      final open = cases.where((c) => c['status'] != 'تم التحليل').length;

      final closed = cases.where((c) => c['status'] == 'تم التحليل').length;
      // حساب وقت الذروة
      final Map<int, int> hourCounts = {};
      for (final c in cases) {
        if (c['created_at'] != null) {
          final dt = DateTime.tryParse(c['created_at'].toString())?.toLocal();
          if (dt != null) {
            hourCounts[dt.hour] = (hourCounts[dt.hour] ?? 0) + 1;
          }
        }
      }

      int peakH = 0, peakC = 0;
      hourCounts.forEach((h, count) {
        if (count > peakC) {
          peakC = count;
          peakH = h;
        }
      });

      final maxC = peakC == 0 ? 1 : peakC;
      final bars = List.generate(
        24,
        (h) => _HourBar(
          hour: h,
          count: hourCounts[h] ?? 0,
          ratio: (hourCounts[h] ?? 0) / maxC,
          isPeak: h == peakH,
        ),
      );

      setState(() {
        _totalCases = cases.length;
        _openCases = open;
        _closedCases = closed;
        _peakHour = peakH;
        _peakCount = peakC;
        _hourBars = bars;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في جلب البيانات: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.grey[100],
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'نشاط القضايا',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: _primary),
            onPressed: _fetchData,
          ),
        ],
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                onRefresh: _fetchData,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildStatCards(),
                    const SizedBox(height: 20),
                    _buildPeakTimeCard(),
                  ],
                ),
              ),
    );
  }

  Widget _buildStatCards() {
    final openPct = _totalCases == 0 ? 0.0 : _openCases / _totalCases;
    final closedPct = _totalCases == 0 ? 0.0 : _closedCases / _totalCases;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'إحصائيات القضايا',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'إجمالي',
                value: '$_totalCases',
                icon: Icons.folder_rounded,
                color: _primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'مفتوحة',
                value: '$_openCases',
                icon: Icons.lock_open_rounded,
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'مغلقة',
                value: '$_closedCases',
                icon: Icons.lock_rounded,
                color: Colors.grey,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'نسبة الحالات',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Row(
                    children: [
                      if (_openCases > 0)
                        Expanded(
                          flex: (openPct * 100).round(),
                          child: Container(
                            height: 20,
                            color: Colors.green,
                            alignment: Alignment.center,
                            child:
                                openPct > 0.12
                                    ? Text(
                                      '${(openPct * 100).round()}%',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                    : const SizedBox.shrink(),
                          ),
                        ),
                      if (_closedCases > 0)
                        Expanded(
                          flex: (closedPct * 100).round(),
                          child: Container(
                            height: 20,
                            color: Colors.grey[400],
                            alignment: Alignment.center,
                            child:
                                closedPct > 0.12
                                    ? Text(
                                      '${(closedPct * 100).round()}%',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                    : const SizedBox.shrink(),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _LegendDot(color: Colors.green, label: 'مفتوحة'),
                    const SizedBox(width: 16),
                    _LegendDot(color: Colors.grey, label: 'مغلقة'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPeakTimeCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.access_time_rounded, color: _primary),
                const SizedBox(width: 8),
                const Text(
                  'وقت الذروة',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_formatHour(_peakHour)}  •  $_peakCount قضية',
                    style: const TextStyle(
                      color: _primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 80,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children:
                    _hourBars.map((bar) {
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1),
                          child: Tooltip(
                            message: '${_formatHour(bar.hour)}: ${bar.count}',
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeOut,
                              height: bar.ratio * 70 + (bar.count > 0 ? 4 : 2),
                              decoration: BoxDecoration(
                                color:
                                    bar.isPeak
                                        ? _primary
                                        : _primary.withOpacity(0.22),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(3),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children:
                  ['12ص', '6ص', '12م', '6م', '12ص']
                      .map(
                        (t) => Text(
                          t,
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[500],
                          ),
                        ),
                      )
                      .toList(),
            ),
          ],
        ),
      ),
    );
  }

  String _formatHour(int h) {
    if (h == 0) return '12:00 ص';
    if (h < 12) return '$h:00 ص';
    if (h == 12) return '12:00 م';
    return '${h - 12}:00 م';
  }
}

// ─── نقطة المفتاح ────────────────────────────────────────────
class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[700])),
      ],
    );
  }
}

// ─── نموذج بيانات الشريط ─────────────────────────────────────
class _HourBar {
  final int hour;
  final int count;
  final double ratio;
  final bool isPeak;

  const _HourBar({
    required this.hour,
    required this.count,
    required this.ratio,
    required this.isPeak,
  });
}

// ─── بطاقة إحصائية ───────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
