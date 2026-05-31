import sys
import os

sys.path.append(
    os.path.abspath(
        os.path.join(os.path.dirname(__file__), "..")
    )
)

from features.free_text.query_enhancer import choose_best_article, enhance_query


def test_enhance_query_hacking():
    result = enhance_query("تم اختراق حسابي")

    assert "دخول غير مشروع" in result
    assert "جريمة معلوماتية" in result


def test_enhance_query_blackmail():
    result = enhance_query("تعرضت لابتزاز")

    assert "تهديد" in result
    assert "الحياة الخاصة" in result

def test_enhance_query_normal_text():
    result = enhance_query("استفسار عام")
    assert result == "استفسار عام"

def test_enhance_query_none_input():
    assert enhance_query(None) == ""

def test_enhance_query_whitespace_only():
    assert enhance_query("   ") == ""

def test_choose_best_article_no_keywords_match():
    # يرجع results[0] مباشرة
    results = [{"article_title": "مقالة A"}, {"article_title": "مقالة B"}]
    assert choose_best_article("سؤال عام", results) == results[0]