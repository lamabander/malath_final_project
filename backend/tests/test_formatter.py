import sys
import os

sys.path.append(
    os.path.abspath(
        os.path.join(os.path.dirname(__file__), "..")
    )
)

import pytest
from features.free_text.formatter import build_final_answer
# =========================
# 1) FULL DATA (HAPPY PATH)
# =========================
def test_formatter_full_data():

    context = {
        "predicted_category_name": "Cyber Crime",
        "crime_names": "جرائم إلكترونية",
        "crime_descriptions": "اختراق وحماية البيانات",
        "article_number": "123",
        "article_title": "Cyber Law",
        "article_content": "Illegal access to systems",
        "penalty_details": "سجن 5 سنوات",
        "reporting_context": "منصة أبشر - الشرطة الإلكترونية"
    }

    result = build_final_answer(context)

    assert "Cyber Crime" in result
    assert "Cyber Law" in result
    assert "123" in result
    assert "Illegal access" in result
    assert "سجن 5 سنوات" in result
    assert "منصة أبشر" in result


# =========================
# 2) MISSING CRIME INFO
# =========================
def test_formatter_missing_crime_name():

    context = {
        "predicted_category_name": "",
        "crime_names": "",
        "crime_descriptions": "",
        "article_number": "123",
        "article_title": "Cyber Law",
        "article_content": "Test content",
        "penalty_details": "سجن",
        "reporting_context": "Police"
    }

    result = build_final_answer(context)

    # ما لازم ينهار
    assert "المادة القانونية" in result
    assert "Cyber Law" in result


# =========================
# 3) MISSING PENALTY
# =========================
def test_formatter_missing_penalty():

    context = {
        "predicted_category_name": "Cyber Crime",
        "crime_names": "جرائم إلكترونية",
        "crime_descriptions": "test",
        "article_number": "123",
        "article_title": "Cyber Law",
        "article_content": "content",
        "penalty_details": "",  # ❌ مفقود
        "reporting_context": "Police"
    }

    result = build_final_answer(context)

    assert "العقوبة" not in result  # لازم ما يظهر القسم


# =========================
# 4) MISSING REPORTING
# =========================
def test_formatter_missing_reporting():

    context = {
        "predicted_category_name": "Cyber Crime",
        "crime_names": "جرائم إلكترونية",
        "crime_descriptions": "test",
        "article_number": "123",
        "article_title": "Cyber Law",
        "article_content": "content",
        "penalty_details": "سجن",
        "reporting_context": ""
    }

    result = build_final_answer(context)

    # الأفضل اختبار عدم وجود بيانات فعلية
    assert "Police" not in result
    assert "999" not in result

# =========================
# 5) ONLY ARTICLE INFO
# =========================
def test_formatter_only_article():

    context = {
        "predicted_category_name": "",
        "crime_names": "",
        "crime_descriptions": "",
        "article_number": "999",
        "article_title": "",
        "article_content": "Some law text",
        "penalty_details": "",
        "reporting_context": ""
    }

    result = build_final_answer(context)

    assert "999" in result
    assert "Some law text" in result


# =========================
# 6) EMPTY CONTEXT
# =========================
def test_formatter_empty_context():

    context = {
        "predicted_category_name": "",
        "crime_names": "",
        "crime_descriptions": "",
        "article_number": "",
        "article_title": "",
        "article_content": "",
        "penalty_details": "",
        "reporting_context": ""
    }

    result = build_final_answer(context)

    # لازم على الأقل يعطي النصيحة
    assert "ما الذي ينبغي على المستخدم فعله" in result
    assert "الأدلة" in result