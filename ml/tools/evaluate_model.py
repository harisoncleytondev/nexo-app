import json
from pathlib import Path
from sklearn.model_selection import train_test_split
from sklearn.metrics import accuracy_score
from sklearn.pipeline import Pipeline
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression

DATASET = Path(__file__).resolve().parents[1] / "data" / "dataset.json"


def evaluate(test_size=0.2, random_state=42):
    data = json.loads(DATASET.read_text(encoding="utf-8"))
    texts = [x["text"] for x in data]
    intents = [x["intent"] for x in data]
    train_x, test_x, train_y, test_y = train_test_split(texts, intents, test_size=test_size, random_state=random_state, stratify=intents)
    model = Pipeline([("tfidf", TfidfVectorizer(ngram_range=(1, 2), strip_accents="unicode")), ("clf", LogisticRegression(max_iter=1000))])
    model.fit(train_x, train_y)
    return accuracy_score(test_y, model.predict(test_x))


if __name__ == "__main__":
    score = evaluate()
    print(f"intent_accuracy={score:.4f}")
    if score < 0.80:
        raise SystemExit("Acurácia abaixo do mínimo de 80%; não adicionar exemplos automaticamente.")
