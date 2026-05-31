import os
from dotenv import load_dotenv
from supabase import create_client, Client

load_dotenv()

SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_SERVICE_KEY = os.getenv("SUPABASE_SERVICE_KEY")

supabase: Client | None = None

if SUPABASE_URL and SUPABASE_SERVICE_KEY:
    supabase = create_client(
        SUPABASE_URL,
        SUPABASE_SERVICE_KEY
    )


LABEL_TO_CATEGORY_NAMES = {
    "ابتزاز إلكتروني": [
        "ابتزاز إلكتروني",
        "نشر الصور أو المقاطع الخاصة بدون إذن",
    ],

    "اختراق حساب": [
        "دخول غير مشروع / اختراق حسابات",
        "اختراق الأنظمة أو المواقع",
    ],

    "تهديد إلكتروني": [
        "تهديد إلكتروني",
    ],

    "احتيال مالي": [
        "احتيال مالي إلكتروني",
        "سرقة البيانات البنكية أو بطاقات الدفع",
    ],

    "سرقة بيانات": [
        "اعتراض البيانات أو التجسس الإلكتروني",
        "إتلاف البيانات أو حذفها أو تعديلها",
        "انتهاك الخصوصية",
    ],

    "انتحال شخصية": [
        "انتحال الهوية الرقمية",
        "إنشاء أو استخدام حسابات مزيفة",
    ],
}


def get_crime_categories_by_label(label: str):

    if not supabase:
        return []

    categories = []

    possible_names = LABEL_TO_CATEGORY_NAMES.get(
        label,
        [label]
    )

    for name in possible_names:

        response = (
            supabase.table("crime_categories")
            .select("*")
            .eq("name", name)
            .execute()
        )

        categories.extend(response.data or [])

    return categories


def get_legal_articles_for_category(category_id: int):

    if not supabase:
        return []

    link_response = (
        supabase.table("legal_article_categories")
        .select("legal_article_id")
        .eq("crime_category_id", category_id)
        .execute()
    )

    article_ids = [
        row["legal_article_id"]
        for row in link_response.data
    ]

    if not article_ids:
        return []

    articles_response = (
        supabase.table("legal_articles")
        .select("*")
        .in_("id", article_ids)
        .execute()
    )

    return articles_response.data or []


def get_reporting_methods_for_category(
    category_id: int
):

    if not supabase:
        return []

    link_response = (
        supabase.table("reporting_method_categories")
        .select("reporting_method_id")
        .eq("crime_category_id", category_id)
        .execute()
    )

    method_ids = [
        row["reporting_method_id"]
        for row in link_response.data
    ]

    if not method_ids:
        return []

    methods_response = (
        supabase.table("reporting_methods")
        .select("*")
        .in_("id", method_ids)
        .execute()
    )

    return methods_response.data or []