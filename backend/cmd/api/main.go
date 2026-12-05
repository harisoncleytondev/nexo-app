package main

import (
	"context"
	"log"
	"net/http"
	"path/filepath"

	"nexo-backend/internal/config"
	"nexo-backend/internal/infra/database"
	"nexo-backend/internal/middleware"
	"nexo-backend/internal/modules/agenda"
	"nexo-backend/internal/modules/assistant"
	"nexo-backend/internal/modules/auth"
	"nexo-backend/internal/modules/bills"
	"nexo-backend/internal/modules/cards"
	"nexo-backend/internal/modules/transactions"

	"github.com/gin-gonic/gin"
)

func corsMiddleware() gin.HandlerFunc {
	return func(c *gin.Context) {
		c.Header("Access-Control-Allow-Origin", "*")
		c.Header("Access-Control-Allow-Methods", "GET, POST, PUT, PATCH, DELETE, OPTIONS")
		c.Header("Access-Control-Allow-Headers", "Origin, Content-Type, Authorization")
		if c.Request.Method == http.MethodOptions {
			c.AbortWithStatus(http.StatusNoContent)
			return
		}
		c.Next()
	}
}

func main() {
	cfg := config.Load()
	ctx := context.Background()

	pool, err := database.Connect(ctx, cfg.DatabaseURL)
	if err != nil {
		log.Fatalf("database connection failed: %v", err)
	}
	defer pool.Close()

	migrationPath := filepath.Join("migrations", "001_init_schema.sql")
	if err := database.RunMigrationFile(ctx, pool, migrationPath); err != nil {
		log.Fatalf("database migration failed: %v", err)
	}

	nlpEngine, err := assistant.NewEngine()
	if err != nil {
		log.Fatalf("NLP engine initialization failed: %v", err)
	}

	authHandler := auth.NewHandler(pool, cfg.JWTSecret, cfg.MaxRegisteredUsers)
	txHandler := transactions.NewHandler(pool)
	billsHandler := bills.NewHandler(pool)
	cardsHandler := cards.NewHandler(pool)
	agendaHandler := agenda.NewHandler(pool)
	assistantHandler := assistant.NewHandler(pool, nlpEngine)

	r := gin.Default()
	r.Use(corsMiddleware())

	r.GET("/health", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"status": "ok", "service": "nexo-backend"})
	})

	api := r.Group("/api/v1")
	{
		api.POST("/auth/register", authHandler.Register)
		api.POST("/auth/login", authHandler.Login)
		api.POST("/auth/guest", authHandler.Guest)

		protected := api.Group("")
		protected.Use(middleware.AuthRequired(cfg.JWTSecret))
		{
			protected.POST("/auth/refresh", authHandler.RefreshToken)
			protected.GET("/bootstrap", authHandler.Bootstrap)
			protected.GET("/me", authHandler.Me)
			protected.PUT("/me", authHandler.UpdateProfile)
			protected.PUT("/me/balance", authHandler.UpdateInitialBalance)
			protected.PUT("/me/theme", authHandler.UpdateTheme)
			protected.PUT("/me/notifications", authHandler.UpdateNotifications)
			protected.DELETE("/me/data", authHandler.ClearAllData)

			protected.GET("/categories", txHandler.ListCategories)
			protected.POST("/categories", txHandler.CreateCategory)
			protected.DELETE("/categories/:id", txHandler.DeleteCategory)

			protected.GET("/transactions", txHandler.List)
			protected.POST("/transactions", txHandler.Create)
			protected.PUT("/transactions/:id", txHandler.Update)
			protected.DELETE("/transactions/:id", txHandler.Delete)

			protected.GET("/bills", billsHandler.List)
			protected.POST("/bills", billsHandler.Create)
			protected.PUT("/bills/:id", billsHandler.Update)
			protected.PATCH("/bills/:id/toggle", billsHandler.ToggleActive)
			protected.POST("/bills/:id/pay", billsHandler.Pay)
			protected.POST("/bills/:id/unpay", billsHandler.Unpay)
			protected.DELETE("/bills/:id", billsHandler.Delete)

			protected.GET("/cards", cardsHandler.List)
			protected.POST("/cards", cardsHandler.Create)
			protected.PUT("/cards/:id", cardsHandler.Update)
			protected.DELETE("/cards/:id", cardsHandler.Delete)
			protected.POST("/cards/:id/purchases", cardsHandler.AddPurchase)
			protected.PUT("/installments/:id", cardsHandler.UpdateInstallment)
			protected.DELETE("/installments/:id", cardsHandler.DeleteInstallment)
			protected.POST("/invoices/:key/pay", cardsHandler.PayInvoice)
			protected.DELETE("/invoices/:key", cardsHandler.DeleteInvoice)

			protected.GET("/agenda/events", agendaHandler.ListEvents)
			protected.POST("/agenda/events", agendaHandler.CreateEvent)
			protected.PUT("/agenda/events/:id", agendaHandler.UpdateEvent)
			protected.DELETE("/agenda/events/:id", agendaHandler.DeleteEvent)

			protected.GET("/tasks", agendaHandler.ListTasks)
			protected.POST("/tasks", agendaHandler.CreateTask)
			protected.PUT("/tasks/:id", agendaHandler.UpdateTask)
			protected.PATCH("/tasks/:id/toggle", agendaHandler.ToggleTask)
			protected.DELETE("/tasks/:id", agendaHandler.DeleteTask)

			protected.POST("/assistant/infer", assistantHandler.Infer)
			protected.POST("/assistant/feedback", assistantHandler.SaveFeedback)
		}
	}

	log.Printf("Nexo backend listening on :%s", cfg.Port)
	if err := r.Run(":" + cfg.Port); err != nil {
		log.Fatalf("server failed: %v", err)
	}
}
