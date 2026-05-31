from fastapi import APIRouter
from pydantic import BaseModel

from core.supabase_client import save_guided_case

from .tree import decision_tree
from .formatter import format_result_message

router = APIRouter()


LABEL_TO_ARABIC = {
    "hacking": "اختراق",
    "blackmail": "ابتزاز إلكتروني",
    "defamation": "تشهير إلكتروني",
    "fraud": "احتيال مالي",
    "privacy_violation": "انتهاك الخصوصية",
    "identity_impersonation": "انتحال هوية",
}


class Answer(BaseModel):
    current_node: str
    selected_option: str
    user_id: str


@router.get("/start")
def start():
    return {
        "node_id": "start",
        **decision_tree["start"]
    }


@router.post("/next")
def next_step(answer: Answer):
    node = decision_tree.get(answer.current_node)

    if not node:
        return {"error": "node not found"}

    next_node_key = node.get("next", {}).get(answer.selected_option)

    if not next_node_key:
        return {"error": "invalid option"}

    next_node = decision_tree[next_node_key]

    if "label" in next_node:
        label = next_node["label"]
        crime_type = LABEL_TO_ARABIC.get(label, label)

        final_message = format_result_message(label)

        save_guided_case(
            user_id=answer.user_id,
            crime_type=crime_type,
            answer=final_message,
        )

        return {
            "node_id": next_node_key,
            "message": final_message,
            "crime_type": crime_type,
            "saved": True,
        }

    if "message" in next_node:
        return {
            "node_id": next_node_key,
            "message": next_node["message"]
        }

    return {
        "node_id": next_node_key,
        **next_node
    }