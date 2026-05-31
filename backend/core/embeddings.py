import requests
from config import COLAB_API_URL


def get_embedding(text: str) -> list:
    """توليد Embedding لنص واحد عبر Colab API"""
    try:
        response = requests.post(
            f"{COLAB_API_URL}/embed",
            json={"prompt": text},
            timeout=120,
        )
        data = response.json()
        if "embedding" not in data:
            print("❌ API لم يرجع مفتاح 'embedding':", data)
            return []
        return data["embedding"]
    except Exception as e:
        print(f"خطأ في توليد embedding: {e}")
        return []


def embed_text(texts: list[str]) -> list[list]:
    """توليد Embeddings لقائمة نصوص"""
    return [get_embedding(text) for text in texts]