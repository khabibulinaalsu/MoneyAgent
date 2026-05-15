# MoneyAgent API

Minimal FastAPI server for message processing.

## Run

```bash
cd server
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python app.py
```

API docs will be available at:

```text
http://127.0.0.1:8000/docs
```

For hot reload during development:

```bash
MONEYAGENT_RELOAD=1 python app.py
```

## LLM provider

The server is prepared for NVIDIA's OpenAI-compatible chat completions API.
Until `NVIDIA_API_KEY` is set, endpoints return mock responses.

```bash
export NVIDIA_API_KEY=...
export NVIDIA_MODEL=meta/llama-3.1-70b-instruct
export NVIDIA_API_URL=https://integrate.api.nvidia.com/v1/chat/completions
```

## Endpoints

### `GET /requirements`

Accepts a message query parameter and returns what data should be sent next.

Request:

```text
GET /requirements?message=%D0%9F%D0%BE%D0%BA%D0%B0%D0%B6%D0%B8%20%D1%80%D0%B0%D1%81%D1%85%D0%BE%D0%B4%D1%8B
```

Response:

```json
{
  "requirements": ["transactions"],
  "period": "last_365"
}
```

When `NVIDIA_API_KEY` is set, this endpoint asks the model to choose the
minimal data requirements and period. The response shape stays the same.

Period values are strings. Supported formats:

```text
last_365
all_history
date_range:2025-01-01:2025-12-31
```

### `GET /answer`

Accepts a message query parameter and previously requested data in the JSON body,
then returns text.

Request:

```http
GET /answer?message=%D0%9F%D0%BE%D0%BA%D0%B0%D0%B6%D0%B8%20%D1%80%D0%B0%D1%81%D1%85%D0%BE%D0%B4%D1%8B

{
  "transactions": [],
  "assets": []
}
```

Response:

```json
"По запросу 'Покажи расходы' за последний год расходы выглядят стабильными, но есть потенциал для оптимизации. Я учел 0 транзакций и 0 ассетов. Совет: проверьте регулярные подписки, установите лимит на необязательные покупки и перенаправьте высвободившуюся сумму в накопления или инвестиции."
```

When `NVIDIA_API_KEY` is set, this endpoint sends the user's message and JSON
body to the model and returns the model's text response.
