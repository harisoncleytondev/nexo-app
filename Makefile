.PHONY: up up-build down logs ps ml-local

up:
	docker compose up -d

up-build:
	docker compose up -d --build

down:
	docker compose down

logs:
	docker compose logs -f

ps:
	docker compose ps

ml-local:
	cd ml && uvicorn app.main:app --reload --port 8000
