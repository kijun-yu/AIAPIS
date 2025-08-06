from openai import OpenAI
import base64
import json

client = OpenAI(
    api_key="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"
)

def encode_image(image_path):
    with open(image_path, "rb") as image_file:
        encoded = base64.b64encode(image_file.read()).decode("utf-8")
    return encoded

def bee_classification(base64_image):
    response = client.chat.completions.create(
        model="gpt-4o-mini",
        messages=[
            {"role": "system", "content": "You are a bee specialist. Always respond strictly in JSON format."},
            {"role": "user", "content": [
                {"type": "text", "text": "Does this bee have an infection? Analyze this bee and respond in JSON format."},
                {"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{base64_image}"}}
            ]}
        ],
        max_tokens=300,
    )
    if not response.choices or not response.choices[0].message.content:
        return {"error": "Empty response from OpenAI"}
    return response.choices[0].message.content

if __name__ == "__main__":
    image_path = "images/test_image.jpg"
    base64_img = encode_image(image_path)
    result = bee_classification(base64_img)
    print(result)
