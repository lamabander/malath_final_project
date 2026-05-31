import sys
import os

sys.path.append(
    os.path.abspath(
        os.path.join(os.path.dirname(__file__), "..")
    )
)

from features.free_text.query_enhancer import choose_best_article

def test_choose_best_article_empty():
    result = choose_best_article("ابتزاز", [])

    assert result is None

def test_choose_best_article_no_keywords():
    results = [
        {"article_title": "A", "article_content": "test"},
        {"article_title": "B", "article_content": "test2"},
    ]

    result = choose_best_article("سؤال عادي", results)

    assert result["article_title"] == "A"

