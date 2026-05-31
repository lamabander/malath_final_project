import requests
from config import COLAB_API_URL

def generate_answer(prompt):
    try:
        response = requests.post(
            f"{COLAB_API_URL}/generate",
            json={"prompt": prompt},
            timeout=300   
        )

        print("Status:", response.status_code)
        print("Raw:", response.text[:300])

        response.raise_for_status()

        data = response.json()

        return data.get("response", "")

    except Exception as e:
        return f"❌ خطأ: {e}"