import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CaseHistoryScreen extends StatefulWidget {
  const CaseHistoryScreen({super.key});

  @override
  State<CaseHistoryScreen> createState() => _CaseHistoryScreenState();
}

class _CaseHistoryScreenState extends State<CaseHistoryScreen> {
  final supabase = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> getCases() async {
    final userId = supabase.auth.currentUser?.id;

    if (userId == null) {
      throw Exception('المستخدم غير مسجل دخول');
    }

    final response = await supabase
        .from('cases')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  String formatDate(dynamic dateValue) {
    if (dateValue == null) return '-';

    final date = DateTime.tryParse(dateValue.toString());
    if (date == null) return '-';

    return '${date.year} / ${date.month.toString().padLeft(2, '0')} / ${date.day.toString().padLeft(2, '0')}';
  }

  void showCaseDetails(Map<String, dynamic> caseData) {
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('تفاصيل القضية'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('نوع الجريمة: ${caseData['crime_type'] ?? '-'}'),
                  const SizedBox(height: 8),
                  Text('رقم القضية: ${caseData['id'] ?? '-'}'),
                  const SizedBox(height: 8),
                  Text('الحالة: ${caseData['status'] ?? '-'}'),
                  const SizedBox(height: 8),
                  Text('التاريخ: ${formatDate(caseData['created_at'])}'),
                  const SizedBox(height: 12),
                  Text(
                    'وصف الواقعة: ${caseData['incident_description'] ?? '-'}',
                  ),
                  const SizedBox(height: 12),
                  Text('نتيجة التحليل: ${caseData['analysis_result'] ?? '-'}'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('إغلاق'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF4C5494);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'سجل القضايا',
          style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: getCases(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'حدث خطأ:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final cases = snapshot.data ?? [];

          if (cases.isEmpty) {
            return const Center(child: Text('لا يوجد قضايا لهذا المستخدم'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: cases.length,
            itemBuilder: (context, index) {
              final caseData = cases[index];

              return CaseCard(
                crimeType: caseData['crime_type'] ?? 'غير محدد',
                caseNumber: caseData['id'].toString(),
                date: formatDate(caseData['created_at']),
                status: caseData['status'] ?? 'قيد المراجعة',
                onDetailsPressed: () => showCaseDetails(caseData),
              );
            },
          );
        },
      ),
    );
  }
}

class CaseCard extends StatelessWidget {
  final String crimeType;
  final String caseNumber;
  final String date;
  final String status;
  final VoidCallback onDetailsPressed;

  const CaseCard({
    super.key,
    required this.crimeType,
    required this.caseNumber,
    required this.date,
    required this.status,
    required this.onDetailsPressed,
  });

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF4C5494);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: primaryColor),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'نوع الجريمة: $crimeType',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            'رقم القضية: ${caseNumber.length > 8 ? caseNumber.substring(0, 8) : caseNumber}',
            style: const TextStyle(fontSize: 15),
          ),
          const SizedBox(height: 8),
          Text('الحالة: $status', style: const TextStyle(fontSize: 15)),
          const SizedBox(height: 8),
          Text('التاريخ: $date', style: const TextStyle(fontSize: 15)),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 3,
              ),
              onPressed: onDetailsPressed,
              child: const Text(
                'عرض التفاصيل',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
