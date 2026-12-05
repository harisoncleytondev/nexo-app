import re
from datetime import datetime, timedelta
from typing import Optional


PAYMENT_KEYWORDS = {
    "pix": "pix",
    "débito": "debito",
    "debito": "debito",
    "crédito": "credito",
    "credito": "credito",
    "dinheiro": "dinheiro",
    "espécie": "dinheiro",
    "boleto": "boleto",
}

MONTHS = {
    "janeiro": 1, "fevereiro": 2, "marco": 3, "março": 3, "abril": 4,
    "maio": 5, "junho": 6, "julho": 7, "agosto": 8, "setembro": 9,
    "outubro": 10, "novembro": 11, "dezembro": 12,
}


def extract_amount(text: str) -> Optional[float]:
    """Extract monetary value in BRL from natural language text."""
    # Match patterns like R$ 1.200,50 | 45,90 | 150.00 | 45 reais | 45
    patterns = [
        r"(?<![\d ])(\d{1,3}(?:\s+\d{3})+)\s*mil\b",
        r"r\$\s*(\d{1,3}(?:[ .]\d{3})+)\s*mil\b",
        r"\b(\d{1,3}(?:[ .]\d{3})+)\s*mil\b",
        r"r\$\s*(\d+(?:[.,]\d+)?)\s*mil\b",
        r"\b(\d+(?:[.,]\d+)?)\s*mil\b",
        r"r\$\s*(\d{1,3}(?:\.\d{3})*(?:,\d{1,2})|\d+(?:[.,]\d{1,2})?)",
        r"(\d{1,3}(?:\.\d{3})*,\d{1,2})",
        r"(\d+(?:[.,]\d{1,2})?)\s*(?:reais|real|conto|contos)",
        r"\b(\d+(?:[.,]\d{1,2})?)\b",
    ]
    for idx, pattern in enumerate(patterns):
        match = re.search(pattern, text, re.IGNORECASE)
        if match:
            raw = match.group(1)
            # Avoid capturing hours like "14" in "14h30" on the generic fallback
            if idx == 3:
                end_pos = match.end()
                if end_pos < len(text) and text[end_pos].lower() in ("h", ":"):
                    continue
            if "mil" in text[match.start():match.end()].lower() and (" " in raw or "." in raw) and "," not in raw:
                raw = raw.replace(" ", "").replace(".", "")
            if "," in raw and "." in raw:
                raw = raw.replace(".", "").replace(",", ".")
            elif "," in raw:
                raw = raw.replace(",", ".")
            try:
                value = float(raw)
                if "mil" in text[match.start():match.end()].lower():
                    value *= 1000
                return value
            except ValueError:
                continue
    return None


def extract_payment_method(text: str) -> Optional[str]:
    lower = text.lower()
    for kw, normalized in PAYMENT_KEYWORDS.items():
        if re.search(rf"\b{re.escape(kw)}\b", lower):
            return normalized
    return None


def extract_date_and_time(text: str, reference: datetime) -> tuple[str, Optional[str]]:
    """Extract date (YYYY-MM-DD) and optional time (HH:MM) from text."""
    lower = text.lower()
    target_date = reference.date()

    if "ontem" in lower:
        target_date = (reference - timedelta(days=1)).date()
    elif "amanhã" in lower or "amanha" in lower:
        target_date = (reference + timedelta(days=1)).date()
    else:
        month_date_match = re.search(r"\bdia\s+(\d{1,2})\s+de\s+([a-zç]+)(?:\s+de\s+(\d{4}))?", lower)
        if month_date_match and month_date_match.group(2) in MONTHS:
            day = int(month_date_match.group(1))
            month = MONTHS[month_date_match.group(2)]
            year = int(month_date_match.group(3) or target_date.year)
            try:
                target_date = target_date.replace(year=year, month=month, day=day)
            except ValueError:
                pass
        # Match "dd/mm/yyyy" or "dd/mm"
        full_date_match = re.search(r"\b(\d{1,2})/(\d{1,2})(?:/(\d{2,4}))?\b", lower)
        if full_date_match and not month_date_match:
            day = int(full_date_match.group(1))
            month = int(full_date_match.group(2))
            year_raw = full_date_match.group(3)
            year = int(year_raw) if year_raw else target_date.year
            if year < 100:
                year += 2000
            try:
                target_date = target_date.replace(year=year, month=month, day=day)
            except ValueError:
                pass
        else:
            # Match "dia 10" or "no dia 10"
            day_match = re.search(r"\bdia\s+(\d{1,2})\b", lower)
            if day_match and not month_date_match:
                day = int(day_match.group(1))
                try:
                    target_date = target_date.replace(day=day)
                except ValueError:
                    pass

    # Time patterns: "14h30", "14h", "10 horas", "10 h", "09:00", "às 10"
    time_match = re.search(
        r"\b(\d{1,2})\s*(?:h(?:oras?)?|horas?|:)\s*(\d{1,2})?\s*(?:m(?:in)?(?:uto)?s?)?\b|(?:às|as)\s+(\d{1,2})(?:\s*:\s*(\d{1,2}))?\s*(?:m(?:in)?(?:uto)?s?)?\b",
        lower,
    )
    extracted_time: Optional[str] = None
    if time_match:
        if time_match.group(1):
            hour = int(time_match.group(1))
            minute = int(time_match.group(2)) if time_match.group(2) else 0
        else:
            hour = int(time_match.group(3))
            minute = int(time_match.group(4)) if time_match.group(4) else 0
        if 0 <= hour <= 23 and 0 <= minute <= 59:
            extracted_time = f"{hour:02d}:{minute:02d}"

    return target_date.isoformat(), extracted_time
