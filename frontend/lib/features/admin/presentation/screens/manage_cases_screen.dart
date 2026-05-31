import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ManageCasesScreen extends StatefulWidget {
  const ManageCasesScreen({super.key});

  @override
  State<ManageCasesScreen> createState() => _ManageCasesScreenState();
}

class _ManageCasesScreenState extends State<ManageCasesScreen> {
  final Color primaryColor = const Color(0xFF4C5494);
  final supabase = Supabase.instance.client;

  final String tableName = 'legal_articles';
  final String primaryKey = 'id';

  bool isLoading = true;
  bool isSaving = false;

  List<Map<String, dynamic>> legalArticles = [];
  List<Map<String, dynamic>> filteredArticles = [];

  final TextEditingController searchController = TextEditingController();

  final Map<dynamic, Map<String, dynamic>> editedRows = {};

  @override
  void initState() {
    super.initState();
    fetchLegalArticles();
  }

  // ─── جلب المواد ─────────────────────────────────────────────
  Future<void> fetchLegalArticles() async {
    try {
      setState(() => isLoading = true);

      final response = await supabase
          .from(tableName)
          .select()
          .order('id', ascending: true);

      legalArticles = List<Map<String, dynamic>>.from(response);
      applySearch();

      setState(() {});
    } catch (e) {
      _showSnackBar('حدث خطأ أثناء جلب البيانات: $e', isError: true);
    } finally {
      setState(() => isLoading = false);
    }
  }

  // ─── بحث وفلترة ─────────────────────────────────────────────
  void applySearch() {
    final text = searchController.text.trim().toLowerCase();

    if (text.isEmpty) {
      filteredArticles = legalArticles;
      return;
    }

    filteredArticles =
        legalArticles.where((article) {
          return article['article_number']?.toString().toLowerCase().contains(
                text,
              ) ??
              false;
        }).toList();
  }

  // ─── التحقق من تكرار رقم المادة ─────────────────────────────
  /// يرجع true إذا رقم المادة موجود مسبقاً (باستثناء نفس الصف عند التعديل)
  bool isArticleNumberDuplicate({
    required String articleNumber,
    dynamic excludeId, // عند التعديل نستثني الصف الحالي
  }) {
    return legalArticles.any((row) {
      final sameNumber =
          row['article_number']?.toString().trim() == articleNumber.trim();
      final differentRow = excludeId == null || row[primaryKey] != excludeId;
      return sameNumber && differentRow;
    });
  }

  void onFieldChanged({
    required dynamic rowId,
    required String column,
    required dynamic value,
  }) {
    editedRows.putIfAbsent(rowId, () => {});
    editedRows[rowId]![column] = value;
  }

  // ─── حفظ التعديلات مع التحقق ────────────────────────────────
  Future<void> updateDatabase() async {
    if (editedRows.isEmpty) {
      _showSnackBar('لا توجد تعديلات للحفظ');
      return;
    }

    // تحقق من تكرار article_number لأي صف معدّل
    for (final entry in editedRows.entries) {
      final rowId = entry.key;
      final changes = entry.value;

      if (changes.containsKey('article_number')) {
        final newNumber = changes['article_number']?.toString() ?? '';
        if (newNumber.isEmpty) {
          _showSnackBar('رقم المادة لا يمكن أن يكون فارغاً', isError: true);
          return;
        }
        if (isArticleNumberDuplicate(
          articleNumber: newNumber,
          excludeId: rowId,
        )) {
          _showSnackBar(
            'رقم المادة "$newNumber" موجود مسبقاً في قاعدة البيانات',
            isError: true,
          );
          return;
        }
      }
    }

    try {
      setState(() => isSaving = true);

      for (final entry in editedRows.entries) {
        await supabase
            .from(tableName)
            .update(entry.value)
            .eq(primaryKey, entry.key);
      }

      editedRows.clear();
      _showSnackBar('تم تحديث قاعدة البيانات بنجاح');
      await fetchLegalArticles();
    } catch (e) {
      _showSnackBar('حدث خطأ أثناء التحديث: $e', isError: true);
    } finally {
      setState(() => isSaving = false);
    }
  }

  // ─── إضافة مادة جديدة مع التحقق ────────────────────────────
  Future<void> showAddArticleDialog() async {
    final articleNumberController = TextEditingController();
    final articleTitleController = TextEditingController();
    final articleContentController = TextEditingController();
    final penaltyDetailsController = TextEditingController();
    final referenceUrlController = TextEditingController();
    final sourceNameController = TextEditingController(
      text: 'نظام مكافحة جرائم المعلوماتية',
    );

    String? numberError;
    String? contentError;

    await showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setDialogState) => AlertDialog(
                  title: const Text('إضافة مادة قانونية جديدة'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // رقم المادة — تحقق فوري من التكرار
                        TextField(
                          controller: articleNumberController,
                          decoration: InputDecoration(
                            labelText: 'رقم المادة *',
                            border: const OutlineInputBorder(),
                            errorText: numberError,
                            suffixIcon:
                                numberError != null
                                    ? const Icon(Icons.error, color: Colors.red)
                                    : articleNumberController.text
                                        .trim()
                                        .isNotEmpty
                                    ? const Icon(
                                      Icons.check_circle,
                                      color: Colors.green,
                                    )
                                    : null,
                          ),
                          onChanged: (val) {
                            final trimmed = val.trim();
                            String? err;
                            if (trimmed.isEmpty) {
                              err = null; // لا رسالة وهو يكتب
                            } else if (isArticleNumberDuplicate(
                              articleNumber: trimmed,
                            )) {
                              err = 'رقم المادة "$trimmed" موجود مسبقاً';
                            }
                            setDialogState(() => numberError = err);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: articleTitleController,
                          decoration: const InputDecoration(
                            labelText: 'عنوان المادة',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: articleContentController,
                          maxLines: 4,
                          decoration: InputDecoration(
                            labelText: 'محتوى المادة *',
                            border: const OutlineInputBorder(),
                            errorText: contentError,
                          ),
                          onChanged: (_) {
                            if (contentError != null) {
                              setDialogState(() => contentError = null);
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: penaltyDetailsController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'تفاصيل العقوبة',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: referenceUrlController,
                          decoration: const InputDecoration(
                            labelText: 'رابط المرجع',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: sourceNameController,
                          decoration: const InputDecoration(
                            labelText: 'اسم المصدر',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('إلغاء'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        final number = articleNumberController.text.trim();
                        final articleContent =
                            articleContentController.text.trim();

                        // ① تحقق من الحقول الفارغة
                        if (number.isEmpty) {
                          setDialogState(
                            () => numberError = 'رقم المادة مطلوب',
                          );
                          return;
                        }
                        if (articleContent.isEmpty) {
                          setDialogState(
                            () => contentError = 'محتوى المادة مطلوب',
                          );
                          return;
                        }

                        // ② تحقق صارم نهائي من التكرار قبل الإرسال
                        if (isArticleNumberDuplicate(articleNumber: number)) {
                          setDialogState(
                            () =>
                                numberError =
                                    'رقم المادة "$number" موجود مسبقاً — لا يمكن الإضافة',
                          );
                          return;
                        }

                        Navigator.pop(context);
                        await _insertArticle(
                          articleNumber: number,
                          articleTitle: articleTitleController.text.trim(),
                          articleContent: articleContent,
                          penaltyDetails: penaltyDetailsController.text.trim(),
                          referenceUrl: referenceUrlController.text.trim(),
                          sourceName: sourceNameController.text.trim(),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                      ),
                      child: const Text(
                        'إضافة',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
          ),
    );
  }

  Future<void> _insertArticle({
    required String articleNumber,
    required String articleTitle,
    required String articleContent,
    required String penaltyDetails,
    required String referenceUrl,
    required String sourceName,
  }) async {
    try {
      setState(() => isLoading = true);

      await supabase.from(tableName).insert({
        'article_number': articleNumber,
        'article_title': articleTitle.isEmpty ? null : articleTitle,
        'article_content': articleContent,
        'penalty_details': penaltyDetails.isEmpty ? null : penaltyDetails,
        'reference_url': referenceUrl.isEmpty ? null : referenceUrl,
        'source_name': sourceName.isEmpty ? null : sourceName,
      });

      _showSnackBar('تمت إضافة المادة بنجاح');
      await fetchLegalArticles();
    } catch (e) {
      _showSnackBar('حدث خطأ أثناء الإضافة: $e', isError: true);
    } finally {
      setState(() => isLoading = false);
    }
  }

  // ─── حذف مادة ────────────────────────────────────────────────
  Future<void> deleteArticle(dynamic articleId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('تأكيد الحذف'),
            content: const Text('هل أنت متأكد من حذف هذه المادة القانونية؟'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('حذف'),
              ),
            ],
          ),
    );

    if (confirm != true) return;

    try {
      await supabase.from(tableName).delete().eq(primaryKey, articleId);

      legalArticles.removeWhere((row) => row[primaryKey] == articleId);
      editedRows.remove(articleId);

      applySearch();
      setState(() {});

      _showSnackBar('تم حذف المادة بنجاح');
    } catch (e) {
      _showSnackBar('حدث خطأ أثناء الحذف: $e', isError: true);
    }
  }

  // ─── واجهة: صندوق البحث ─────────────────────────────────────
  Widget buildSearchBox() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        controller: searchController,
        decoration: InputDecoration(
          hintText: 'ابحث برقم المادة (مثال: المادة الأولى)',
          prefixIcon: const Icon(Icons.search),
          suffixIcon:
              searchController.text.isEmpty
                  ? null
                  : IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      searchController.clear();
                      setState(() => applySearch());
                    },
                  ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.white,
        ),
        onChanged: (_) {
          setState(() => applySearch());
        },
      ),
    );
  }

  // ─── واجهة: بطاقة المادة ────────────────────────────────────
  Widget buildArticleCard(Map<String, dynamic> row) {
    final rowId = row[primaryKey];

    return Card(
      key: ValueKey('card_$rowId'),
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'المادة ID: $rowId',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: primaryColor,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'حذف',
                  onPressed: () => deleteArticle(rowId),
                  icon: const Icon(Icons.delete, color: Colors.red),
                ),
              ],
            ),
            const SizedBox(height: 12),

            _readOnlyField('created_at', row['created_at']?.toString() ?? ''),

            // article_number مع تحقق من التكرار أثناء التعديل
            buildEditableFieldWithValidation(
              rowId: rowId,
              column: 'article_number',
              value: row['article_number'],
            ),

            buildEditableField(
              rowId: rowId,
              column: 'article_title',
              value: row['article_title'],
            ),
            buildEditableField(
              rowId: rowId,
              column: 'article_content',
              value: row['article_content'],
            ),
            buildEditableField(
              rowId: rowId,
              column: 'penalty_details',
              value: row['penalty_details'],
            ),
            buildEditableField(
              rowId: rowId,
              column: 'reference_url',
              value: row['reference_url'],
            ),
            buildEditableField(
              rowId: rowId,
              column: 'source_name',
              value: row['source_name'],
            ),

            const Text(
              'embedding: غير قابل للتعديل من الواجهة',
              style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
            ),
          ],
        ),
      ),
    );
  }

  // ─── حقل قابل للتعديل مع تحقق من تكرار رقم المادة ──────────
  Widget buildEditableFieldWithValidation({
    required dynamic rowId,
    required String column,
    required dynamic value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _DuplicateCheckField(
        initialValue: value?.toString() ?? '',
        label: column,
        onValidChanged: (newValue) {
          final parsedValue = newValue.trim().isEmpty ? null : newValue.trim();
          onFieldChanged(rowId: rowId, column: column, value: parsedValue);
        },
        isDuplicate:
            (val) =>
                isArticleNumberDuplicate(articleNumber: val, excludeId: rowId),
      ),
    );
  }

  // ─── حقل قابل للتعديل عادي ──────────────────────────────────
  Widget buildEditableField({
    required dynamic rowId,
    required String column,
    required dynamic value,
  }) {
    final textValue = value?.toString() ?? '';
    final maxLines =
        (column == 'article_content' || column == 'penalty_details') ? 4 : 1;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        initialValue: textValue,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: column,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          filled: true,
          fillColor: Colors.white,
        ),
        onChanged: (newValue) {
          onFieldChanged(
            rowId: rowId,
            column: column,
            value: newValue.trim().isEmpty ? null : newValue.trim(),
          );
        },
      ),
    );
  }

  Widget _readOnlyField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        initialValue: value,
        readOnly: true,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          filled: true,
          fillColor: Colors.grey.shade200,
        ),
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : primaryColor,
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.grey[100],
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'إدارة المواد القانونية',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: primaryColor,
        onPressed: showAddArticleDialog,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('إضافة', style: TextStyle(color: Colors.white)),
      ),
      body:
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                children: [
                  buildSearchBox(),

                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: isSaving ? null : updateDatabase,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                        ),
                        child:
                            isSaving
                                ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                                : const Text(
                                  'تحديث قاعدة البيانات',
                                  style: TextStyle(color: Colors.white),
                                ),
                      ),
                    ),
                  ),

                  // عداد النتائج
                  Padding(
                    padding: const EdgeInsets.only(
                      left: 16,
                      right: 16,
                      bottom: 4,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        'النتائج: ${filteredArticles.length} من ${legalArticles.length}',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                    ),
                  ),

                  Expanded(
                    child:
                        filteredArticles.isEmpty
                            ? const Center(child: Text('لا توجد نتائج'))
                            : RefreshIndicator(
                              onRefresh: fetchLegalArticles,
                              child: ListView.builder(
                                key: ValueKey(searchController.text),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                itemCount: filteredArticles.length,
                                itemBuilder:
                                    (context, index) => buildArticleCard(
                                      filteredArticles[index],
                                    ),
                              ),
                            ),
                  ),
                ],
              ),
    );
  }
}

// ─── Widget مستقل للتحقق من تكرار رقم المادة ────────────────────
/// يستخدم StatefulWidget منفصل عشان يتحكم في errorText بشكل مستقل
/// بدون ما يعيد بناء الصفحة كلها
class _DuplicateCheckField extends StatefulWidget {
  final String initialValue;
  final String label;
  final void Function(String) onValidChanged;
  final bool Function(String) isDuplicate;

  const _DuplicateCheckField({
    required this.initialValue,
    required this.label,
    required this.onValidChanged,
    required this.isDuplicate,
  });

  @override
  State<_DuplicateCheckField> createState() => _DuplicateCheckFieldState();
}

class _DuplicateCheckFieldState extends State<_DuplicateCheckField> {
  String? _errorText;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: widget.initialValue,
      decoration: InputDecoration(
        labelText: widget.label,
        errorText: _errorText,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        filled: true,
        fillColor: Colors.white,
        suffixIcon:
            _errorText != null
                ? const Icon(Icons.warning_amber_rounded, color: Colors.orange)
                : null,
      ),
      onChanged: (newValue) {
        final trimmed = newValue.trim();
        final isDup = trimmed.isNotEmpty && widget.isDuplicate(trimmed);

        setState(() {
          _errorText = isDup ? 'رقم المادة موجود مسبقاً' : null;
        });

        if (!isDup) {
          widget.onValidChanged(newValue);
        }
      },
    );
  }
}
