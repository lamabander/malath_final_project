from supabase import create_client
from embeddings import get_embedding
from config import SUPABASE_URL, SUPABASE_KEY

supabase = create_client(SUPABASE_URL, SUPABASE_KEY)

# جلب جميع المواد
data = supabase.table("legal_articles").select("id, article_content").execute()

for row in data.data:
    article_id = row["id"]
    text = row["article_content"]

    # توليد Embedding جديد 768
    embedding = get_embedding(text)

    # تحديث العمود القديم
    supabase.table("legal_articles").update({
        "embedding": embedding
    }).eq("id", article_id).execute()

print("تم تحديث كل المواد بنجاح بالأبعاد الجديدة 768!")