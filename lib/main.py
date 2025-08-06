from fastapi import FastAPI, HTTPException
import base64
import json
import re
import os
import uvicorn
from openai import OpenAI

client = OpenAI(
    api_key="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"
)

def clean_json_response(response_text: str) -> str:
    match = re.search(r"```json\s*([\s\S]+?)\s*```", response_text)
    return match.group(1) if match else response_text

def bee_classification(base64_image: str) -> dict:
    response = client.chat.completions.create(
        model="gpt-4o-mini",
        messages=[
            {
                "role": "system",
                "content": (
                    "You are a bee specialist. Your goal is to classify if a bee has a mite infection. "
                    "Return a JSON response with exactly these keys: "
                    "infection (with a value 'yes' or 'no'), accuracy (a decimal between 0 and 1), "
                    "and description (a text explanation). Do not wrap your JSON in markdown."
                )
            },
            {
                "role": "user",
                "content": [
                    {
                        "type": "text",
                        "text": "Does this bee have an infection? Analyze this bee and respond in JSON format with keys infection, accuracy, and description."
                    },
                    {
                        "type": "image_url",
                        "image_url": {
                            "url": base64_image
                        }
                    }
                ]
            }
        ],
        max_tokens=300,
    )
    raw_response = response.choices[0].message.content
    cleaned = clean_json_response(raw_response)
    try:
        data = json.loads(cleaned)
        if "infection" not in data and "infected" in data:
            data["infection"] = data.pop("infected")
        if "accuracy" not in data and "percentage" in data:
            data["accuracy"] = data.pop("percentage")
        return data
    except Exception as e:
        return {"error": "Failed to parse JSON", "raw_response": raw_response, "exception": str(e)}

app = FastAPI()

@app.post("/classify-bee")
async def classify_bee_endpoint(data: dict):
    if "image" not in data:
        raise HTTPException(status_code=400, detail="No image data found")
    base64_image = data["image"]
    try:
        result = bee_classification(base64_image)
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)
