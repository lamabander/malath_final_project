import sys
import os

sys.path.append(
    os.path.abspath(
        os.path.join(os.path.dirname(__file__), "..")
    )
)

import pytest
from unittest.mock import patch

from features.free_text.context_builder import get_case_context, EMPTY_CONTEXT


# =========================
# 1) SUCCESS / HAPPY PATH
# =========================
@patch("features.free_text.context_builder.get_embedding")
@patch("features.free_text.context_builder.search_case_examples")
@patch("features.free_text.context_builder.get_articles_by_category_id")
@patch("features.free_text.context_builder.choose_best_article")
@patch("features.free_text.context_builder.get_categories_by_article_id")
@patch("features.free_text.context_builder.get_reporting_methods_by_categories")
def test_get_case_context_success(
    mock_reporting,
    mock_categories,
    mock_best_article,
    mock_articles,
    mock_examples,
    mock_embedding,
):

    mock_embedding.return_value = [0.1, 0.2]

    mock_examples.return_value = [
        {"category_id": 1, "crime_category_name": "Cyber Crime"}
    ]

    mock_articles.return_value = [
        {
            "id": 10,
            "article_number": "123",
            "article_title": "Cyber Law",
            "article_content": "Illegal access",
            "penalty_details": "5 years imprisonment",
            "reference_url": "url"
        }
    ]

    mock_best_article.return_value = mock_articles.return_value[0]

    mock_categories.return_value = [
        {"id": 1, "name": "Cyber Crime", "description": "Hacking systems"}
    ]

    mock_reporting.return_value = [
        {
            "method_name": "Online Portal",
            "authority_name": "Police",
            "channel_type": "Website",
            "description": "Report online",
            "contact_link": None,
            "contact_number": "999",
            "regions_note": None
        }
    ]

    result = get_case_context("اختراق حساب")

    assert result["found"] is True
    assert result["article_id"] == 10
    assert result["predicted_category_id"] == 1
    assert result["article_number"] == "123"
    assert "Cyber Crime" in result["crime_names"]


# =========================
# 2) EMBEDDING FAILS
# =========================
@patch("features.free_text.context_builder.get_embedding")
def test_get_case_context_embedding_fails(mock_embedding):

    mock_embedding.return_value = None

    result = get_case_context("اختراق")

    assert result == EMPTY_CONTEXT


# =========================
# 3) NO CASE EXAMPLES
# =========================
@patch("features.free_text.context_builder.get_embedding")
@patch("features.free_text.context_builder.search_case_examples")
@patch("features.free_text.context_builder.search_articles")
@patch("features.free_text.context_builder.choose_best_article")
def test_get_case_context_no_examples(
    mock_best,
    mock_search,
    mock_examples,
    mock_embedding,
):

    mock_embedding.return_value = [0.1, 0.2]
    mock_examples.return_value = []

    mock_search.return_value = [
        {
            "id": 1,
            "article_number": "111",
            "article_title": "General Law",
            "article_content": "Test content",
        }
    ]

    mock_best.return_value = mock_search.return_value[0]

    result = get_case_context("سؤال عادي")

    assert result["found"] is True
    assert result["article_id"] == 1


# =========================
# 4) NO ARTICLES FOUND
# =========================
@patch("features.free_text.context_builder.get_embedding")
@patch("features.free_text.context_builder.search_case_examples")
@patch("features.free_text.context_builder.search_articles")
def test_get_case_context_no_articles(
    mock_search,
    mock_examples,
    mock_embedding,
):

    mock_embedding.return_value = [0.1]
    mock_examples.return_value = []
    mock_search.return_value = []

    result = get_case_context("اختراق")

    assert result == EMPTY_CONTEXT


# =========================
# 5) BEST ARTICLE RETURNS NONE
# =========================
@patch("features.free_text.context_builder.get_embedding")
@patch("features.free_text.context_builder.search_case_examples")
@patch("features.free_text.context_builder.search_articles")
@patch("features.free_text.context_builder.choose_best_article")
def test_get_case_context_best_article_none(
    mock_best,
    mock_search,
    mock_examples,
    mock_embedding,
):

    mock_embedding.return_value = [0.1]
    mock_examples.return_value = []

    mock_search.return_value = [
        {"id": 1, "article_title": "Test", "article_content": "Test"}
    ]

    mock_best.return_value = None

    result = get_case_context("اختراق")

    assert result == EMPTY_CONTEXT


# =========================
# 6) EMPTY REPORTING METHODS
# =========================
@patch("features.free_text.context_builder.get_embedding")
@patch("features.free_text.context_builder.search_case_examples")
@patch("features.free_text.context_builder.get_articles_by_category_id")
@patch("features.free_text.context_builder.choose_best_article")
@patch("features.free_text.context_builder.get_categories_by_article_id")
@patch("features.free_text.context_builder.get_reporting_methods_by_categories")
def test_get_case_context_empty_reporting(
    mock_reporting,
    mock_categories,
    mock_best_article,
    mock_articles,
    mock_examples,
    mock_embedding,
):

    mock_embedding.return_value = [0.1]

    mock_examples.return_value = [
        {"category_id": 1, "crime_category_name": "Cyber Crime"}
    ]

    mock_articles.return_value = [
        {
            "id": 10,
            "article_number": "123",
            "article_title": "Cyber Law",
            "article_content": "Test",
        }
    ]

    mock_best_article.return_value = mock_articles.return_value[0]

    mock_categories.return_value = [{"id": 1, "name": "Cyber Crime"}]

    mock_reporting.return_value = []

    result = get_case_context("اختراق")

    assert result["found"] is True
    assert result["reporting_context"] == "غير مذكور صراحة في البيانات"