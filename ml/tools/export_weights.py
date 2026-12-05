import json
import sys
from pathlib import Path

ROOT_ML = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT_ML))

from app.classifier import NexoClassifier  # noqa: E402


def serialize_pipeline(pipeline):
    union = pipeline.named_steps["features"]
    clf = pipeline.named_steps["clf"]

    word_vec = union.transformer_list[0][1]
    char_vec = union.transformer_list[1][1]

    return {
        "classes": [str(c) for c in clf.classes_],
        "coef": [[float(x) for x in row] for row in clf.coef_],
        "intercept": [float(x) for x in clf.intercept_],
        "word": {
            "vocab": {str(k): int(v) for k, v in word_vec.vocabulary_.items()},
            "idf": [float(x) for x in word_vec.idf_],
            "ngram_min": int(word_vec.ngram_range[0]),
            "ngram_max": int(word_vec.ngram_range[1]),
        },
        "char": {
            "vocab": {str(k): int(v) for k, v in char_vec.vocabulary_.items()},
            "idf": [float(x) for x in char_vec.idf_],
            "ngram_min": int(char_vec.ngram_range[0]),
            "ngram_max": int(char_vec.ngram_range[1]),
        },
    }


def main() -> None:
    classifier = NexoClassifier()
    out_path = ROOT_ML.parent / "backend" / "internal" / "modules" / "assistant" / "weights.json"
    out_path.parent.mkdir(parents=True, exist_ok=True)

    payload = {
        "intent_model": serialize_pipeline(classifier.intent_pipeline),
        "category_models": {
            intent: serialize_pipeline(pipe)
            for intent, pipe in classifier.category_pipelines.items()
        },
    }

    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(payload, f, ensure_ascii=False)

    print(f"Exported weights to {out_path} ({out_path.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
