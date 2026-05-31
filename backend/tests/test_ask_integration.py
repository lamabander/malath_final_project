import sys
import os

sys.path.append(
    os.path.abspath(
        os.path.join(os.path.dirname(__file__), "..")
    )
)

import pytest
from unittest.mock import patch, MagicMock
from fastapi.testclient import TestClient
from features.free_text.router import router
from fastapi import FastAPI

app = FastAPI()
app.include_router(router)
client = TestClient(app)


MOCK_CONTEXT = {
    "found": True,
    "article_id": 10,
    "category_ids": [1],
    "predicted_category_id": 1,
    "predicted_category_name": "جرائم المعلوماتية",
    "crime_names": "جرائم إلكترونية",
    "crime_descriptions": "اختراق الأنظمة",
    "article_number": "3",
    "article_title": "الدخول غير المشروع",
    "article_content": "يُعاقب كل من يدخل بغير حق...",
    "penalty_details": "السجن مدة لا تزيد على سنة",
    "reference_url": "https://example.com",
    "reporting_context": "البوابة الإلكترونية للشرطة",
}

EMPTY_CONTEXT = {
    "found": False,
    "article_id": None,
    "category_ids": [],
    "predicted_category_id": None,
    "predicted_category_name": "",
    "crime_names": "",
    "crime_descriptions": "",
    "article_number": "",
    "article_title": "",
    "article_content": "",
    "penalty_details": "",
    "reference_url": "",
    "reporting_context": "",
}


# =========================
# IT-01: Happy Path
# =========================
@patch("features.free_text.router.save_case")
@patch("features.free_text.router.build_final_answer", return_value="إجابة قانونية كاملة")
@patch("features.free_text.router.get_case_context", return_value=MOCK_CONTEXT)
@patch("features.free_text.router.enhance_query", return_value="اختراق حساب الكتروني دخول غير مشروع")
def test_ask_happy_path(mock_enhance, mock_context, mock_answer, mock_save):
    response = client.post("/ask", json={"question": "تم اختراق حسابي", "user_id": "u1"})

    assert response.status_code == 200
    data = response.json()
    assert data["answer"] == "إجابة قانونية كاملة"
    assert data["matched_data"]["article_id"] == 10
    assert data["matched_data"]["predicted_category_name"] == "جرائم المعلوماتية"
    mock_save.assert_called_once()


# =========================
# IT-02: context not found → رسالة افتراضية
# =========================
@patch("features.free_text.router.get_case_context", return_value=EMPTY_CONTEXT)
@patch("features.free_text.router.enhance_query", return_value="استفسار غير موجود")
def test_ask_not_found(mock_enhance, mock_context):
    response = client.post("/ask", json={"question": "استفسار غير موجود", "user_id": "u1"})

    assert response.status_code == 200
    assert response.json()["answer"] == "لم يتم العثور على معلومات قانونية كافية للإجابة."


# =========================
# IT-03: Blackmail query → enrichment يشتغل
# =========================
@patch("features.free_text.router.save_case")
@patch("features.free_text.router.build_final_answer", return_value="معلومات عن الابتزاز")
@patch("features.free_text.router.get_case_context", return_value=MOCK_CONTEXT)
@patch("features.free_text.router.enhance_query", return_value="تعرضت لابتزاز تهديد الحياة الخاصة جريمة معلوماتية")
def test_ask_blackmail_enrichment(mock_enhance, mock_context, mock_answer, mock_save):
    response = client.post("/ask", json={"question": "تعرضت لابتزاز", "user_id": "u2"})

    assert response.status_code == 200
    # تأكد إن enhance_query استقبل السؤال الأصلي
    mock_enhance.assert_called_once_with("تعرضت لابتزاز")
    # تأكد إن get_case_context استقبل الـ query المحسّن
    mock_context.assert_called_once_with("تعرضت لابتزاز تهديد الحياة الخاصة جريمة معلوماتية")


# =========================
# IT-04: save_case يفشل → الجواب يرجع عادي
# =========================
@patch("features.free_text.router.save_case", side_effect=Exception("DB error"))
@patch("features.free_text.router.build_final_answer", return_value="إجابة قانونية")
@patch("features.free_text.router.get_case_context", return_value=MOCK_CONTEXT)
@patch("features.free_text.router.enhance_query", return_value="اختراق")
def test_ask_save_case_fails(mock_enhance, mock_context, mock_answer, mock_save):
    response = client.post("/ask", json={"question": "اختراق", "user_id": "u3"})

    assert response.status_code == 200
    assert response.json()["answer"] == "إجابة قانونية"


# =========================
# IT-05: matched_data يحتوي كل الحقول
# =========================
@patch("features.free_text.router.save_case")
@patch("features.free_text.router.build_final_answer", return_value="إجابة")
@patch("features.free_text.router.get_case_context", return_value=MOCK_CONTEXT)
@patch("features.free_text.router.enhance_query", return_value="اختراق حساب")
def test_ask_matched_data_schema(mock_enhance, mock_context, mock_answer, mock_save):
    response = client.post("/ask", json={"question": "اختراق حساب", "user_id": "u4"})

    matched = response.json()["matched_data"]
    expected_keys = [
        "article_id", "category_ids", "predicted_category_id",
        "predicted_category_name", "crime_names", "crime_descriptions",
        "article_number", "article_title", "article_content",
        "penalty_details", "reference_url", "reporting_context",
    ]
    for key in expected_keys:
        assert key in matched, f"Missing key: {key}"


# =========================
# IT-06: ترتيب الاستدعاءات صحيح
# =========================
@patch("features.free_text.router.save_case")
@patch("features.free_text.router.build_final_answer", return_value="إجابة")
@patch("features.free_text.router.get_case_context", return_value=MOCK_CONTEXT)
@patch("features.free_text.router.enhance_query", return_value="اختراق محسّن")
def test_ask_call_order(mock_enhance, mock_context, mock_answer, mock_save):
    client.post("/ask", json={"question": "اختراق حسابي", "user_id": "u1"})

    mock_enhance.assert_called_once_with("اختراق حسابي")
    mock_context.assert_called_once_with("اختراق محسّن")
    mock_answer.assert_called_once_with(MOCK_CONTEXT)


# =========================
# IT-07: سؤال فاضي → no crash
# =========================
@patch("features.free_text.router.get_case_context", return_value=EMPTY_CONTEXT)
@patch("features.free_text.router.enhance_query", return_value="")
def test_ask_empty_question(mock_enhance, mock_context):
    response = client.post("/ask", json={"question": "", "user_id": "u1"})

    assert response.status_code == 200
    assert response.json()["answer"] == "لم يتم العثور على معلومات قانونية كافية للإجابة."


# =========================
# IT-08: Whitespace فقط → no crash
# =========================
@patch("features.free_text.router.get_case_context", return_value=EMPTY_CONTEXT)
@patch("features.free_text.router.enhance_query", return_value="")
def test_ask_whitespace_question(mock_enhance, mock_context):
    response = client.post("/ask", json={"question": "   ", "user_id": "u1"})

    assert response.status_code == 200
    assert response.json()["answer"] == "لم يتم العثور على معلومات قانونية كافية للإجابة."


# =========================
# IT-09: predicted_category_name يوصل للـ response
# =========================
@patch("features.free_text.router.save_case")
@patch("features.free_text.router.build_final_answer", return_value="إجابة")
@patch("features.free_text.router.get_case_context", return_value=MOCK_CONTEXT)
@patch("features.free_text.router.enhance_query", return_value="ابتزاز إلكتروني")
def test_ask_predicted_category_in_response(mock_enhance, mock_context, mock_answer, mock_save):
    response = client.post("/ask", json={"question": "ابتزاز إلكتروني", "user_id": "u5"})

    matched = response.json()["matched_data"]
    assert matched["predicted_category_name"] == "جرائم المعلوماتية"
    assert matched["predicted_category_id"] == 1