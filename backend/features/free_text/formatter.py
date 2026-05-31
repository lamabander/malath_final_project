def build_final_answer(context_data: dict) -> str:
    lines = []

    crime_name = context_data.get("predicted_category_name") or context_data.get("crime_names", "")    
    crime_descriptions = context_data.get("crime_descriptions", "")
    article_number = context_data.get("article_number", "")
    article_title = context_data.get("article_title", "")
    article_content = context_data.get("article_content", "")
    penalty_details = context_data.get("penalty_details", "")
    reporting_context = context_data.get("reporting_context", "")

    if crime_name:
      lines.append(
         f"نوع الجريمة:\n{crime_name}"
    )

    if (
        crime_descriptions
        and crime_descriptions != "غير مذكور صراحة في البيانات"
    ):
        lines.append(
            f"وصف الجريمة:\n{crime_descriptions}"
        )

    article_label = " - ".join(
        [x for x in [article_number, article_title] if x]
    )

    if article_label:
        lines.append(
            f"المادة القانونية:\n{article_label}"
        )

    if article_content:
        lines.append(
            f"النص القانوني:\n{article_content}"
        )

    if (
        penalty_details
        and penalty_details != "غير مذكور صراحة في البيانات"
    ):
        lines.append(
            f"العقوبة:\n{penalty_details}"
        )

    if (
        reporting_context
        and reporting_context != "غير مذكور صراحة في البيانات"
    ):
        lines.append(
            f"طرق التبليغ الرسمية:\n{reporting_context}"
        )

    # نصيحة
    advice = (
        "الاحتفاظ بالأدلة مثل لقطات الشاشة والروابط واسم الحساب "
        "أو رقم الجوال أو أي محادثات مرتبطة بالواقعة، ثم استخدام "
        "إحدى طرق التبليغ الرسمية المناسبة."
    )

    lines.append(
        f"ما الذي ينبغي على المستخدم فعله:\n{advice}"
    )

    return "\n\n".join(lines)