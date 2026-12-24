# Project tools are pinned in go.mod's tool directive, so `go tool X` gives
# everyone -- including CI -- the same version. golangci-lint is the exception:
# its maintainers advise against go get -tool, so install it with brew.

.PHONY: help up down logs ps test test-race cover lint fmt vet generate diff vuln sec check build run migrate-status psql clean

help: ## Show this help
	@grep -hE '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN{FS=":.*?## "}{printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

up: ## Build and start the app and database
	docker compose up --build -d

down: ## Stop everything
	docker compose down

logs: ## Follow the app logs
	docker compose logs -f app

ps: ## Show container status
	docker compose ps

build: ## Build the server binary into bin/
	go build -trimpath -o bin/server ./cmd/server

run: ## Run the server locally with .env loaded (needs a reachable database)
	@set -a; if [ -f .env ]; then . ./.env; fi; set +a; go run ./cmd/server

fmt: ## Format our Go code (not _parked/, which gofmt would otherwise rewrite)
	gofmt -l -w cmd internal

vet: ## Run go vet
	go vet ./...

test: ## Run the tests
	go test ./...

test-race: ## Run the tests with the race detector
	go test -race ./...

cover: ## Run tests and open the coverage report
	go test -coverprofile=coverage.out ./...
	go tool cover -html=coverage.out

generate: ## Regenerate sqlc code
	go tool sqlc generate

diff: ## Fail if the generated sqlc code is stale
	go tool sqlc diff

vuln: ## Scan dependencies and code for known problems
	go tool govulncheck ./...
	go tool gosec -quiet -exclude-dir=_parked ./...

sec: vuln ## Alias for vuln

lint: ## Run golangci-lint (brew install golangci-lint)
	golangci-lint run

migrate-status: ## Show the applied migration version for the listening schema (needs make up)
	@docker compose exec -T db psql -U dev -d spotifytops -c 'SELECT version, dirty FROM listening.schema_migrations'

psql: ## Open a psql shell in the database container
	docker compose exec db psql -U dev -d spotifytops

check: diff lint test-race vuln ## Everything CI runs (diff, not generate, so stale sqlc code fails here too)

clean: ## Remove build output
	rm -rf bin coverage.out
