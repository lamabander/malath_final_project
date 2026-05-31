from core.embeddings import get_embedding
from core.supabase_client import (
    search_articles,
    search_case_examples,
    get_articles_by_category_id,
    get_categories_by_article_id,
    get_reporting_methods_by_categories,
)
from features.free_text.query_enhancer import choose_best_article

EMPTY_CONTEXT = {
    "found": False,
    "article_id": None,
    "category_ids": [],
    "predicted_category_id": None,
    "crime_names": "",
    "crime_descriptions": "",
    "article_number": "",
    "article_title": "",
    "article_content": "",
    "penalty_details": "",
    "reference_url": "",
    "reporting_context": "",
}


def build_categories_text(categories: list[dict]):
    if not categories:
        return "غير مذكور صراحة في البيانات", "غير مذكور صراحة في البيانات", []

    category_ids, names, descriptions = [], [], []

    for category in categories:
        category_ids.append(category.get("id"))
        names.append(category.get("name") or "غير مذكور")
        descriptions.append(category.get("description") or "غير مذكور")

    return "، ".join(names), " | ".join(descriptions), category_ids


def build_reporting_context(reporting_methods: list[dict]) -> str:
    if not reporting_methods:
        return "غير مذكور صراحة في البيانات"

    parts = []

    for idx, method in enumerate(reporting_methods, start=1):
        parts.append(
            f"{idx}- اسم طريقة التبليغ: {method.get('method_name', 'غير مذكور')}\n"
            f"الجهة المختصة: {method.get('authority_name', 'غير مذكور')}\n"
            f"نوع القناة: {method.get('channel_type', 'غير مذكور')}\n"
            f"الوصف: {method.get('description', 'غير مذكور')}\n"
            f"الرابط: {method.get('contact_link') or 'غير مذكور'}\n"
            f"رقم التواصل: {method.get('contact_number') or 'غير مذكور'}\n"
            f"ملاحظات المناطق: {method.get('regions_note') or 'غير مذكور'}"
        )

    return "\n\n".join(parts)


def get_case_context(user_query: str) -> dict:
    try:
        query_embedding = get_embedding(user_query)

        if not query_embedding:
            return EMPTY_CONTEXT

        # 1) نحدد أقرب تصنيف من dataset
        example_matches = search_case_examples(query_embedding, match_count=1)

        predicted_category_id = None
        predicted_category_name = ""
        if example_matches:
          predicted_category_id = example_matches[0].get("category_id")
          predicted_category_name = example_matches[0].get("crime_category_name", "")

          print(f"Predicted category: {predicted_category_name}")

        # 2) نجيب المواد المرتبطة بهذا التصنيف
        if predicted_category_id:
            results = get_articles_by_category_id(predicted_category_id)
        else:
            results = search_articles(query_embedding, match_count=3)

        # 3) لو ما لقينا مواد من التصنيف، نرجع للبحث العام
        if not results:
            results = search_articles(query_embedding, match_count=3)

        best_article = choose_best_article(user_query, results)

        if not best_article:
            return EMPTY_CONTEXT

        article_id = best_article.get("id")

        categories = get_categories_by_article_id(article_id) if article_id else []
        crime_names, crime_descriptions, category_ids = build_categories_text(categories)

        reporting_methods = (
            get_reporting_methods_by_categories(category_ids)
            if category_ids
            else []
        )
        reporting_context = build_reporting_context(reporting_methods)

        return {
            "found": True,
            "article_id": article_id,
            "category_ids": category_ids,
            "predicted_category_id": predicted_category_id,
            "predicted_category_name": predicted_category_name,
            "crime_names": crime_names,
            "crime_descriptions": crime_descriptions,
            "article_number": best_article.get("article_number", "") or "",
            "article_title": best_article.get("article_title", "") or "",
            "article_content": best_article.get("article_content", "") or "",
            "penalty_details": best_article.get("penalty_details", "") or "",
            "reference_url": best_article.get("reference_url", "") or "",
            "reporting_context": reporting_context,

        }

    except Exception as e:
        print(f"⚠️ خطأ في تجهيز البيانات: {e}")
        return EMPTY_CONTEXT