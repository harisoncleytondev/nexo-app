import json
from pathlib import Path
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity

DATA = Path(__file__).resolve().parent.parent / "data" / "description_examples.json"


class DescriptionModel:
    """Supervised nearest-example extractor for the short transaction subject."""

    def __init__(self):
        examples = json.loads(DATA.read_text(encoding="utf-8"))
        self.texts = [item["text"] for item in examples]
        self.descriptions = [item["description"] for item in examples]
        self.vectorizer = TfidfVectorizer(analyzer="char_wb", ngram_range=(3, 5), lowercase=True)
        self.matrix = self.vectorizer.fit_transform(self.texts)

    def predict(self, text: str) -> tuple[str, float]:
        query = self.vectorizer.transform([text])
        similarities = cosine_similarity(query, self.matrix)[0]
        index = int(similarities.argmax())
        return self.descriptions[index], round(float(similarities[index]), 4)
