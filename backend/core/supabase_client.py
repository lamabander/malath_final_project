from supabase import create_client, Client
from config import SUPABASE_URL, SUPABASE_KEY

supabase: Client = create_client(SUPABASE_URL, SUPABASE_KEY)


# Free Text Feature

def search_articles(query_embedding, match_count=3):
    """بحث عن المواد القانونية الأقرب للـ embedding"""
    try:
        result = supabase.rpc(
            "match_legal_articles",
            {
                "query_embedding": query_embedding,
                "match_count": match_count,
            },
        ).execute()
        return result.data if result.data else []
    except Exception as e:
        print(f"⚠️ خطأ في search_articles: {e}")
        return []

def search_case_examples(query_embedding, match_count=1):
    """البحث عن أقرب مثال من dataset"""
    try:
        response = supabase.rpc(
            "match_case_examples",
            {
                "query_embedding": query_embedding,
                "match_count": match_count,
            },
        ).execute()

        return response.data if response.data else []

    except Exception as e:
        print(f"⚠️ خطأ في search_case_examples: {e}")
        return []
def get_articles_by_category_id(category_id: int):
    """جلب المواد القانونية المرتبطة بتصنيف معيّن"""
    try:
        link_response = (
            supabase.table("legal_article_categories")
            .select("legal_article_id")
            .eq("crime_category_id", category_id)
            .execute()
        )

        article_ids = [
            row["legal_article_id"]
            for row in link_response.data
            if row.get("legal_article_id") is not None
        ]

        if not article_ids:
            return []

        articles_response = (
            supabase.table("legal_articles")
            .select(
                "id, article_number, article_title, article_content, penalty_details, reference_url"
            )
            .in_("id", article_ids)
            .execute()
        )

        return articles_response.data or []

    except Exception as e:
        print(f"⚠️ خطأ في get_articles_by_category_id: {e}")
        return [] 
def get_categories_by_article_id(article_id: int):
    """جلب فئات الجريمة المرتبطة بالمادة القانونية"""
    try:
        result = (
            supabase.table("legal_article_categories")
            .select("crime_categories(id, name, description)")
            .eq("legal_article_id", article_id)
            .execute()
        )
        rows = result.data if result.data else []
        categories = []
        seen_ids = set()
        for row in rows:
            category = row.get("crime_categories")
            if not category:
                continue
            category_id = category.get("id")
            if category_id in seen_ids:
                continue
            seen_ids.add(category_id)
            categories.append(category)
        return categories
    except Exception as e:
        print(f"⚠️ خطأ في get_categories_by_article_id: {e}")
        return []


def get_reporting_methods_by_categories(category_ids: list[int]):
    """جلب طرق التبليغ المرتبطة بعدة فئات"""
    try:
        if not category_ids:
            return []
        result = (
            supabase.table("reporting_method_categories")
            .select(
                "reporting_methods(id, method_name, authority_name, channel_type, "
                "description, contact_link, contact_number, regions_note, is_active)"
            )
            .in_("crime_category_id", category_ids)
            .execute()
        )
        rows = result.data if result.data else []
        methods = []
        seen_ids = set()
        for row in rows:
            method = row.get("reporting_methods")
            if not method:
                continue
            if not method.get("is_active", True):
                continue
            method_id = method.get("id")
            if method_id in seen_ids:
                continue
            seen_ids.add(method_id)
            methods.append(method)
        return methods
    except Exception as e:
        print(f"⚠️ خطأ في get_reporting_methods_by_categories: {e}")
        return []


def save_case(user_id: str,question: str, answer: str, article_id: int, crime_type: str):
    """حفظ حالة المستخدم في جدول cases"""
    try:
        result = (
            supabase.table("cases")
            .insert(
                {
                    "user_id": user_id,
                    "crime_type": crime_type,
                    "incident_description": question,
                    "analysis_result": answer,
                    "legal_article_id": article_id,
                    "status": "تم التحليل",
                    "conversation": [
                        {"role": "user", "content": question},
                        {"role": "assistant", "content": answer},
                    ],
                }
            )
            .execute()
        )
        return result.data if result.data else None
    except Exception as e:
        print(f"⚠️ خطأ في save_case: {e}")
        return None


# ─────────────────────────────────────────
# Guided Selection Feature
# ─────────────────────────────────────────

def get_crime_category_by_label(label: str, label_map: dict):
    """يجيب الجريمة من جدول crime_categories باستخدام أكثر من اسم محتمل"""
    possible_names = label_map.get(label, [label])
    for name in possible_names:
        try:
            response = (
                supabase.table("crime_categories")
                .select("*")
                .eq("name", name)
                .limit(1)
                .execute()
            )
            if response.data:
                return response.data[0]
        except Exception:
            pass
    return None


def get_legal_articles_for_category(category_id: int):
    """يجيب المواد القانونية المرتبطة بالجريمة"""
    try:
        link_response = (
            supabase.table("legal_article_categories")
            .select("legal_article_id")
            .eq("crime_category_id", category_id)
            .execute()
        )
        article_ids = [
            row["legal_article_id"]
            for row in link_response.data
            if row.get("legal_article_id") is not None
        ]
        if not article_ids:
            return []
        articles_response = (
            supabase.table("legal_articles")
            .select(
                "id, article_number, article_title, article_content, penalty_details, reference_url"
            )
            .in_("id", article_ids)
            .execute()
        )
        return articles_response.data or []
    except Exception:
        return []


def get_reporting_methods_for_category(category_id: int):
    """يجيب طرق التبليغ المرتبطة بالجريمة"""
    try:
        link_response = (
            supabase.table("reporting_method_categories")
            .select("reporting_method_id")
            .eq("crime_category_id", category_id)
            .execute()
        )
        method_ids = [
            row["reporting_method_id"]
            for row in link_response.data
            if row.get("reporting_method_id") is not None
        ]
        if not method_ids:
            return []
        methods_response = (
            supabase.table("reporting_methods")
            .select("id, method_name, authority_name, channel_type, description")
            .in_("id", method_ids)
            .execute()
        )
        return methods_response.data or []
    except Exception:
        return []

def save_guided_case(
    user_id: str,
    crime_type: str,
    answer: str,
    crime_category_id: int | None = None,
):
    try:
        result = (
            supabase.table("cases")
            .insert(
                {
                    "user_id": user_id,
                    "incident_description": "تم تحديد نوع الجريمة من خلال الاختيارات",
                    "crime_type": crime_type,
                    "crime_category_id": crime_category_id,
                    "analysis_result": answer,
                    "status": "تم التحليل",
                    "conversation": [
                        {"role": "system", "content": "Guided selection result"},
                        {"role": "assistant", "content": answer},
                    ],
                }
            )
            .execute()
        )

        return result.data if result.data else None

    except Exception as e:
        print(f"⚠️ خطأ في save_guided_case: {e}")
        return None