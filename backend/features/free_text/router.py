from fastapi import APIRouter
from pydantic import BaseModel

from core.supabase_client import save_case
from features.free_text.query_enhancer import enhance_query
from features.free_text.context_builder import get_case_context
from features.free_text.formatter import build_final_answer

router = APIRouter(tags=["Free Text"])


class QuestionRequest(BaseModel):
    question: str
    user_id: str


@router.post("/ask")
def ask(req: QuestionRequest):
    enhanced_query = enhance_query(req.question)
    context_data = get_case_context(enhanced_query)

    if not context_data["found"]:
        return {"answer": "لم يتم العثور على معلومات قانونية كافية للإجابة."}

    answer = build_final_answer(context_data)

    try:
        save_case(
            user_id=req.user_id,
            question=req.question,
            answer=answer,
            article_id=context_data["article_id"],
            crime_type=context_data.get(
                "predicted_category_name",
                "جريمة معلوماتية"
            ),
        )
    except Exception as e:
        print(f"⚠️ تعذر حفظ الحالة: {e}")

    return {
        "answer": answer,
        "matched_data": {
            "article_id": context_data["article_id"],
            "category_ids": context_data["category_ids"],
            "predicted_category_id": context_data.get("predicted_category_id"),
            "predicted_category_name": context_data.get("predicted_category_name"),
            "crime_names": context_data["crime_names"],
            "crime_descriptions": context_data["crime_descriptions"],
            "article_number": context_data["article_number"],
            "article_title": context_data["article_title"],
            "article_content": context_data["article_content"],
            "penalty_details": context_data["penalty_details"],
            "reference_url": context_data["reference_url"],
            "reporting_context": context_data["reporting_context"],
        },
    }