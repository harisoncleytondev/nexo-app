.PHONY: up up-build down logs ps backend-local

up:
	docker compose up -d

up-build:
	docker compose up -d --build --remove-orphans

down:
	docker compose down

logs:
	docker compose logs -f

ps:
	docker compose ps

backend-local:
	cd backend && go run ./cmd/api
