import os
from dotenv import load_dotenv

load_dotenv()

# روابط ومفاتيح Supabase
SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_KEY = os.getenv("SUPABASE_SERVICE_KEY")

# اسم نموذج ALLaM في Colab
MODEL_NAME = "ALLaM-AI/ALLaM-7B-Instruct-preview"

# موديل embeddings ثابت لكل العمليات (رفع البيانات والبحث)
EMBEDDING_MODEL = "intfloat/multilingual-e5-base"

# URL API Colab (لـ RAG و embeddings)
COLAB_API_URL = os.getenv("COLAB_API_URL")