import sys
import os
import time
import pandas as pd

# عشان Python يقدر يشوف مجلد core
sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from core.supabase_client import supabase
from core.embeddings import get_embedding

CSV_PATH = r"C:\Users\96655\Downloads\malath_dataset_1000_unique.csv"

# غيّري الرقم حسب آخر رقم وقف عنده + 1
START_FROM = 838

LABEL_TO_CATEGORY_ID = {
    "hacking": 1,
    "blackmail": 10,
    "defamation": 12,
    "fraud": 7,
    "privacy_violation": 13,
    "identity_impersonation": 9,
}

df = pd.read_csv(CSV_PATH)

print(df.head())
print(df.columns)
print(df["label"].unique())
print(f"Total rows: {len(df)}")

for index, row in df.iterrows():
    row_number = index + 1

    if row_number < START_FROM:
        continue

    text = row["text"]
    label = row["label"]

    category_id = LABEL_TO_CATEGORY_ID.get(label)

    if not category_id:
        print(f"Skipped {row_number}: unknown label = {label}")
        continue

    try:
        embedding = get_embedding(text)

        if not embedding:
            print(f"Skipped {row_number}: embedding فاضي أو الاتصال فصل")
            continue

        supabase.table("case_examples").insert({
            "example_text": text,
            "dataset_label": label,
            "category_id": category_id,
            "embedding": embedding,
        }).execute()

        print(f"Inserted {row_number}")

        # تهدئة بسيطة عشان ما يضغط على Colab/ngrok
        time.sleep(0.3)

    except Exception as e:
        print(f"Error at row {row_number}: {e}")
        continue

print("Done.")