from .db import (
    supabase,
    get_crime_categories_by_label,
    get_legal_articles_for_category,
    get_reporting_methods_for_category
)


def format_result_message(label: str):

    base_message = (
        f"بعد تحليل إجاباتك، "
        f"تم تصنيف الحالة كالتالي:\n{label}"
    )

    if not supabase:
        return (
            base_message +
            "\n\nتعذر الاتصال بقاعدة البيانات."
        )

    categories = get_crime_categories_by_label(
        label
    )

    if not categories:
        return (
            base_message +
            "\n\nلم يتم العثور على بيانات مرتبطة."
        )

    all_articles = []
    all_methods = []

    for category in categories:

        category_id = category["id"]

        all_articles.extend(
            get_legal_articles_for_category(
                category_id
            )
        )

        all_methods.extend(
            get_reporting_methods_for_category(
                category_id
            )
        )

    parts = [base_message]

    if all_articles:

        seen_titles = set()
        article_texts = []

        for article in all_articles:

            title = article.get(
                "article_title",
                ""
            )

            if title in seen_titles:
                continue

            seen_titles.add(title)

            article_texts.append(
                f"• {title}\n"
                f"{article.get('article_content')}"
            )

        parts.append(
            "\nالمواد القانونية:\n"
            + "\n\n".join(article_texts[:5])
        )

    if all_methods:

        seen_methods = set()
        method_texts = []

        for method in all_methods:

            name = method.get(
                "method_name",
                ""
            )

            if name in seen_methods:
                continue

            seen_methods.add(name)

            method_texts.append(
                f"• {name}"
            )

        parts.append(
            "\nطرق التبليغ:\n"
            + "\n".join(method_texts[:5])
        )

    return "\n".join(parts)