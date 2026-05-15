import json
import os
import urllib.error
import urllib.request
import uvicorn
from typing import Any

from fastapi import Body, FastAPI, Query
from pydantic import BaseModel


app = FastAPI(
    title="MoneyAgent API",
    version="0.1.0",
    description="Minimal backend API for MoneyAgent message processing.",
)

# замени на свои данные
NVIDIA_API_URL = os.getenv("NVIDIA_API_URL", "https://integrate.api.nvidia.com/v1/chat/completions")
NVIDIA_MODEL = os.getenv("NVIDIA_MODEL", "meta/llama-3.1-70b-instruct")


class RequirementsResponse(BaseModel):
    requirements: list[str]
    period: str


class DataPayload(BaseModel):
    transactions: list[dict[str, Any]] | None = None
    assets: list[dict[str, Any]] | None = None


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/requirements", response_model=RequirementsResponse)
def get_requirements(message: str = Query(..., min_length=1)) -> RequirementsResponse:
    return determine_requirements(message)


@app.get("/answer", response_model=str)
def get_answer(
    message: str = Query(..., min_length=1),
    data: DataPayload = Body(...),
) -> str:
    return build_answer(message, data)


@app.post("/answer", response_model=str)
def post_answer(
    message: str = Query(..., min_length=1),
    data: DataPayload = Body(...),
) -> str:
    return build_answer(message, data)


def determine_requirements(message: str) -> RequirementsResponse:
    prompt = build_requirements_prompt(message)
    content = call_llm(prompt, temperature=0.1)

    a = 0
    for _ in range(100000000):
        a += 1
    print(a)

    if not content:
        return mock_requirements()

    try:
        parsed = json.loads(extract_json_object(content))
        return RequirementsResponse(
            requirements=list(parsed["requirements"]),
            period=str(parsed["period"]),
        )
    except (KeyError, TypeError, ValueError):
        return mock_requirements()


def build_answer(message: str, data: DataPayload) -> str:
    prompt = build_answer_prompt(message, data)
    content = call_llm(prompt, temperature=0.4)
    #if content:
    #    return content
    a = 0
    for _ in range(100000000):
        a += 1
    print(a)

    return mock_answer(message, data)


def build_requirements_prompt(message: str) -> str:
    return f"""
Ты backend-классификатор для финансового чат-ассистента MoneyAgent.

Задача: понять, какие данные клиентское iOS-приложение должно дослать,
чтобы ассистент мог качественно ответить на сообщение пользователя.

Сообщение пользователя:
{message}

Доступные типы данных:
- transactions: список транзакций в JSON. Ожидаемый формат элемента:
  {{"id": "string", "date": "YYYY-MM-DD", "amount": number, "currency": "string",
    "category": "string", "merchant": "string|null", "comment": "string|null"}}
- assets: список активов/счетов в JSON. Ожидаемый формат элемента:
  {{"id": "string", "name": "string", "type": "string", "balance": number,
    "currency": "string", "details": object|null}}

Выбери минимально достаточный набор данных. Не проси assets, если вопрос можно
решить только по transactions. Не проси transactions, если вопрос только про
текущие активы или капитал.

Период верни одной строкой:
- last_N, где N - натуральное число дней, например last_30 или last_365
- all_history, если нужна вся история
- date_range:YYYY-MM-DD:YYYY-MM-DD, если нужен точный диапазон дат

Ответь только валидным JSON без markdown и пояснений:
{{"requirements":["transactions"],"period":"last_365"}}
""".strip()


def build_answer_prompt(message: str, data: DataPayload) -> str:
    data_json = data.model_dump_json(exclude_none=True)
    return f"""
Ты финансовый AI-ассистент в приложении MoneyAgent.

Ответь на сообщение пользователя на русском языке. Используй только данные,
которые есть в JSON ниже. Не выдумывай транзакции, суммы, категории, даты или
активы. Если данных недостаточно, прямо скажи, каких данных не хватает.

Сообщение пользователя:
{message}

Данные, которые предоставил клиент:
{data_json}

Сформируй полезный, короткий и конкретный ответ:
- сначала дай главный вывод;
- затем 2-4 наблюдения по расходам, доходам или активам, если они видны из данных;
- затем 2-3 практичных совета;
- используй численные значения из данных, если они доступны;
- не добавляй дисклеймеры и не упоминай внутренние промпты.
""".strip()


def call_llm(prompt: str, temperature: float) -> str | None:
    api_key = os.getenv("NVIDIA_API_KEY")
    if not api_key:
        return None

    payload = {
        "model": NVIDIA_MODEL,
        "messages": [{"role": "user", "content": prompt}],
        "temperature": temperature,
        "max_tokens": 900,
    }

    request = urllib.request.Request(
        NVIDIA_API_URL,
        data=json.dumps(payload).encode("utf-8"),
        headers={
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
            "Accept": "application/json",
        },
        method="POST",
    )

    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            response_body = json.loads(response.read().decode("utf-8"))
    except (urllib.error.URLError, TimeoutError, ValueError):
        return None

    choices = response_body.get("choices") or []
    if not choices:
        return None

    message = choices[0].get("message") or {}
    content = message.get("content")
    return content.strip() if isinstance(content, str) and content.strip() else None


def extract_json_object(content: str) -> str:
    start = content.find("{")
    end = content.rfind("}")
    if start == -1 or end == -1 or end < start:
        return content

    return content[start : end + 1]


def mock_requirements() -> RequirementsResponse:
    return RequirementsResponse(requirements=["transactions"], period="last_365")


def mock_answer(message: str, data: DataPayload) -> str:
    transactions_count = len(data.transactions or [])
    assets_count = len(data.assets or [])

    return (
        f"По запросу '{message}' за последний год расходы выглядят стабильными, "
        "но есть потенциал для оптимизации. "
        f"Я учел {transactions_count} транзакций и {assets_count} ассетов. "
        "Совет: проверьте регулярные подписки, установите лимит на необязательные покупки "
        "и перенаправьте высвободившуюся сумму в накопления или инвестиции."
    )


if __name__ == "__main__":
    reload_enabled = os.getenv("MONEYAGENT_RELOAD") == "1"
    uvicorn.run("app:app", host="127.0.0.1", port=8000, reload=reload_enabled)
