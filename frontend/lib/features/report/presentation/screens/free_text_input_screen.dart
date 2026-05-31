import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class FreeTextInputScreen extends StatefulWidget {
  const FreeTextInputScreen({super.key});

  @override
  State<FreeTextInputScreen> createState() => _FreeTextInputScreenState();
}

class _FreeTextInputScreenState extends State<FreeTextInputScreen> {
  final TextEditingController controller = TextEditingController();
  final List<Map<String, dynamic>> messages = [];
  final ScrollController scrollController = ScrollController();

  final String apiUrl = "http://10.0.2.2:8000/ask";

  Future<void> sendMessage() async {
    if (controller.text.trim().isEmpty) return;

    final text = controller.text.trim();

    setState(() {
      messages.add({"text": text, "isUser": true});

      messages.add({
        "text": "جاري تحليل سؤالك...",
        "isUser": false,
        "loading": true,
      });
    });

    controller.clear();
    scrollToBottom();

    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"question": text, "user_id": userId}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final String botReply = data["answer"] ?? "لا يوجد رد من السيرفر.";
        final Map<String, dynamic>? sections =
            data["sections"] is Map<String, dynamic>
                ? data["sections"] as Map<String, dynamic>
                : null;

        setState(() {
          messages.removeLast();
          messages.add({
            "text": botReply,
            "isUser": false,
            "sections": sections,
          });
        });
      } else {
        setState(() {
          messages.removeLast();
          messages.add({
            "text": "حدث خطأ في السيرفر: ${response.statusCode}",
            "isUser": false,
          });
        });
      }
    } catch (e) {
      setState(() {
        messages.removeLast();
        messages.add({"text": "خطأ في الاتصال: $e", "isUser": false});
      });
    }

    scrollToBottom();
  }

  void scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!scrollController.hasClients) return;
      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  String shortenLongLinks(String text) {
    return text.replaceAllMapped(
      RegExp(r'https?:\/\/[^\s]+'),
      (_) => 'رابط التبليغ الرسمي',
    );
  }

  Widget buildUserMessage(String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      constraints: const BoxConstraints(maxWidth: 260),
      decoration: BoxDecoration(
        color: const Color(0xFFEEEEEE),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.right,
        style: const TextStyle(color: Colors.black, fontSize: 14, height: 1.5),
      ),
    );
  }

  Widget buildLoadingBubble() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      constraints: const BoxConstraints(maxWidth: 310),
      decoration: BoxDecoration(
        color: const Color(0xFF4C5494),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Text(
        "جاري تحليل سؤالك...",
        textDirection: TextDirection.rtl,
        style: TextStyle(color: Colors.white, fontSize: 14),
      ),
    );
  }

  Widget buildSectionCard({required String title, required String content}) {
    if (content.trim().isEmpty) return const SizedBox.shrink();

    final formattedContent = shortenLongLinks(content.trim());

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF4C5494),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            formattedContent,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> buildSectionWidgets(
    Map<String, dynamic>? sections,
    String fallbackText,
  ) {
    if (sections == null || sections.isEmpty) {
      return [buildSectionCard(title: "الإجابة", content: fallbackText)];
    }

    final List<Widget> widgets = [];

    void addSection(String title, String key) {
      final value = sections[key];
      if (value is String &&
          value.trim().isNotEmpty &&
          value.trim() != "غير مذكور صراحة في البيانات") {
        widgets.add(buildSectionCard(title: title, content: value));
      }
    }

    addSection("1- نوع الجريمة أو الفئات المرتبطة", "crime_names");
    addSection("2- ماذا تعني هذه الجريمة", "crime_descriptions");

    final articleNumber = sections["article_number"]?.toString() ?? "";
    final articleTitle = sections["article_title"]?.toString() ?? "";

    final articleLabel = [
      articleNumber,
      articleTitle,
    ].where((e) => e.trim().isNotEmpty).join(" - ");

    if (articleLabel.isNotEmpty) {
      widgets.add(
        buildSectionCard(title: "3- المادة القانونية", content: articleLabel),
      );
    }

    addSection("4- النص القانوني", "article_content");
    addSection("5- العقوبة", "penalty_details");
    addSection("6- التبليغ", "reporting_context");
    addSection("7- النصيحة", "advice");

    if (widgets.isEmpty) {
      widgets.add(buildSectionCard(title: "الإجابة", content: fallbackText));
    }

    return widgets;
  }

  Widget buildBotMessage({
    required String text,
    required bool isLoading,
    Map<String, dynamic>? sections,
  }) {
    if (isLoading) return buildLoadingBubble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: buildSectionWidgets(sections, text),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            const SizedBox(height: 50),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: Color(0xFF4C5494),
                    ),
                    onPressed: () {
                      Navigator.pushReplacementNamed(context, '/home');
                    },
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Image.asset("assets/images/logo.png", width: 28),
                      const SizedBox(width: 6),
                      const Text(
                        "ملاذ",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4C5494),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                ],
              ),
            ),

            const SizedBox(height: 12),
            const Text("online", style: TextStyle(color: Color(0xFF3ABF38))),
            const SizedBox(height: 12),
            const Divider(),

            Expanded(
              child: ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final msg = messages[index];
                  final isUser = msg["isUser"] == true;
                  final text = msg["text"] ?? "";
                  final isLoading = msg["loading"] == true;
                  final sections = msg["sections"];

                  if (isUser) {
                    return Align(
                      alignment: Alignment.centerRight,
                      child: buildUserMessage(text),
                    );
                  }

                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Image.asset("assets/images/logo.png", width: 22),
                        const SizedBox(width: 6),
                        Flexible(
                          child: buildBotMessage(
                            text: text,
                            isLoading: isLoading,
                            sections:
                                sections is Map<String, dynamic>
                                    ? sections
                                    : null,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      textAlign: TextAlign.right,
                      onSubmitted: (_) => sendMessage(),
                      decoration: InputDecoration(
                        hintText: "اكتب مشكلتك...",
                        filled: true,
                        fillColor: const Color(0xFFEEEEEE),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: sendMessage,
                    icon: const Icon(Icons.send, color: Color(0xFF4C5494)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
