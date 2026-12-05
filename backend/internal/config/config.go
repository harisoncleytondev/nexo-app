package config

import (
	"os"
	"strconv"
)

type Config struct {
	Port               string
	DatabaseURL        string
	JWTSecret          string
	MaxRegisteredUsers int
}

func Load() Config {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	dbURL := os.Getenv("DATABASE_URL")
	if dbURL == "" {
		dbURL = "postgres://nexo:nexo_dev_password@localhost:5432/nexo_db?sslmode=disable"
	}

	secret := os.Getenv("JWT_SECRET")
	if secret == "" {
		secret = "nexo-local-dev-secret-change-in-production"
	}

	maxUsers := 2
	if raw := os.Getenv("MAX_REGISTERED_USERS"); raw != "" {
		if v, err := strconv.Atoi(raw); err == nil && v > 0 {
			maxUsers = v
		}
	}

	return Config{
		Port:               port,
		DatabaseURL:        dbURL,
		JWTSecret:          secret,
		MaxRegisteredUsers: maxUsers,
	}
}
