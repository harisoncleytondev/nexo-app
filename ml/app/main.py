from datetime import datetime
import re
from typing import Optional
from fastapi import FastAPI
from pydantic import BaseModel, Field

from app.classifier import NexoClassifier
from app.extractor import extract_amount, extract_date_and_time, extract_payment_method
from app.description_model import DescriptionModel

app = FastAPI(
    title="Nexo NLP/ML Service",
    version="0.1.0",
    description="Serviço de interpretação de linguagem natural para finanças, agenda e tarefas.",
)

classifier = NexoClassifier()
description_model = DescriptionModel()


def clean_description(text: str) -> str:
    """Extract the transaction subject from free-form conversational text."""
    value = text.strip().lower()
    # Find the semantic action boundary instead of enumerating greetings.
    action = re.search(
        r"\b(?:gastei|paguei|comprei|peguei|levei|adquiri|consumi|usei|assinei|"
        r"recebi|ganhei|vendi|entrou|caiu|depositaram|investi|rendeu)\b",
        value,
    )
    if action:
        value = value[action.end():].lstrip(" ,:;-\")")
    value = re.sub(r"\b(?:r\$\s*)?\d{1,3}(?:[. ]\d{3})*(?:[,.]\d+)?\s*(?:mil|reais|real|conto|contos|pila)\b", "", value)
    value = re.sub(r"\b(?:por|de|no valor de)\s*$", "", value)
    value = re.sub(r"\b(?:no|na|em|pelo|pela)\s+(?:pix|d[ée]bito|cr[ée]dito|cart[ãa]o|dinheiro)\b", "", value)
    value = re.sub(r"\b(?:hj|hoje|ontem|amanh[ãa]|aqui|agora|dia\s+\d{1,2}|\d{1,2}/\d{1,2})\b", "", value)
    value = re.sub(r"\b(?:às|as)\s+\d{1,2}(?::\d{1,2})?\s*(?:h|horas?|m|minutos?)?\b", "", value)
    value = re.sub(r"\s+", " ", value).strip(" ,.-")
    return value or text.strip()


class InferRequest(BaseModel):
    text: str = Field(..., min_length=1, description="Mensagem em linguagem natural")
    reference_datetime: Optional[datetime] = Field(
        default=None,
        description="Data/hora de referência (ISO 8601). Se omitida, usa o horário atual.",
    )


class InferData(BaseModel):
    amount: Optional[float] = None
    description: str
    suggested_category: str
    payment_method: Optional[str] = None
    date: str
    time: Optional[str] = None


class InferResponse(BaseModel):
    intent: str
    confidence: float
    data: InferData


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.post("/infer", response_model=InferResponse)
def infer(req: InferRequest) -> InferResponse:
    ref_dt = req.reference_datetime or datetime.now()
    intent, confidence, category = classifier.predict(req.text)
    amount = extract_amount(req.text) if intent in ("despesa", "receita") else None
    payment = extract_payment_method(req.text) if intent in ("despesa", "receita") else None
    date_str, time_str = extract_date_and_time(req.text, ref_dt)
    description = clean_description(req.text)

    return InferResponse(
        intent=intent,
        confidence=confidence,
        data=InferData(
            amount=amount,
            description=description,
            suggested_category=category,
            payment_method=payment,
            date=date_str,
            time=time_str,
        ),
    )
