def enhance_query(q: str) -> str:
    """تحسين استعلام المستخدم لرفع دقة البحث"""

    # ✅ معالجة القيم الفارغة أو None
    if q is None:
        return ""

    q = q.strip()

    # لو صار فاضي بعد التنظيف
    if q == "":
        return ""

    # تصحيح خطأ إملائي بسيط
    q = q.replace("بظرق", "بطريق")

    # حالات التوسيع حسب الجريمة
    if "اختراق" in q:
        return q + " حساب الكتروني دخول غير مشروع جريمة معلوماتية"

    if "احتيال" in q and "مالي" not in q:
        return q + " احتيال مالي بيانات بنكية انتحال صفة"

    if "ابتزاز" in q:
        return q + " ابتزاز تهديد الحياة الخاصة جريمة معلوماتية"

    if "تشهير" in q:
        return q + " التشهير إلحاق الضرر الحياة الخاصة"

    if "نشر" in q and ("صوري" in q or "صورة" in q or "صورة لي" in q):
        return q + " نشر صور خاصة انتهاك الخصوصية التشهير الحياة الخاصة"

    if "صور" in q and "خاصة" in q:
        return q + " الحياة الخاصة نشر الصور الخاصة دون إذن"

    if ("دخل" in q or "الدخول" in q) and "حساب" in q:
        return q + " دخول غير مشروع حساب جريمة معلوماتية"

    # ✅ fallback: يرجع النص كما هو إذا ما انطبق أي شرط
    return q


def choose_best_article(user_query: str, results: list[dict]):
    """اختيار أفضل مادة قانونية من نتائج البحث"""

    if not results:
        return None

    query = user_query.strip()

    priority_keywords = {
        "نشر": ["الحياة الخاصة", "التشهير", "الصور", "الخصوصية", "الكاميرا"],
        "صوري": ["الحياة الخاصة", "التشهير", "الصور", "الخصوصية", "الكاميرا"],
        "ابتزاز": ["ابتزازه", "تهديد", "الحياة الخاصة"],
        "تشهير": ["التشهير", "إلحاق الضرر"],
        "اختراق": ["الدخول غير المشروع", "موقع إلكتروني", "نظام معلوماتي"],
        "حساب": ["الدخول غير المشروع", "حساب", "موقع إلكتروني"],
        "احتيال": ["الاحتيال", "اسم كاذب", "انتحال صفة", "بيانات بنكية"],
        "بنكية": ["بيانات بنكية", "ائتمانية", "أموال"],
    }

    matched_keywords = []

    for key, words in priority_keywords.items():
        if key in query:
            matched_keywords = words
            break

    if not matched_keywords:
        return results[0]

    scored = []

    for article in results:
        text = f"{article.get('article_title', '')} {article.get('article_content', '')}"

        score = sum(1 for word in matched_keywords if word in text)
        similarity = article.get("similarity", 0) or 0

        scored.append((score + similarity * 0.3, article))

    scored.sort(key=lambda x: x[0], reverse=True)

    return scored[0][1] if scored else results[0]