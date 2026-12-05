FROM golang:alpine AS builder

WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download

COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -o /nexo-api ./cmd/api

FROM alpine:3.21
WORKDIR /app
COPY --from=builder /nexo-api ./nexo-api
COPY migrations ./migrations

EXPOSE 8080
CMD ["./nexo-api"]
