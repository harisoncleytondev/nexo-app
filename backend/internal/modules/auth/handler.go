package auth

import (
	"context"
	"fmt"
	"net/http"
	"strings"
	"time"

	"nexo-backend/internal/middleware"

	"github.com/gin-gonic/gin"
	"github.com/jackc/pgx/v5/pgxpool"
	"golang.org/x/crypto/bcrypt"
)

type Handler struct {
	pool      *pgxpool.Pool
	jwtSecret string
}

func NewHandler(pool *pgxpool.Pool, jwtSecret string) *Handler {
	return &Handler{pool: pool, jwtSecret: jwtSecret}
}

func seedDefaultCategories(ctx context.Context, pool *pgxpool.Pool, userID string) {
	defaults := []struct {
		name     string
		isIncome bool
		color    int64
	}{
		{"Alimentação", false, 0xFF6D38E8},
		{"Transporte", false, 0xFF0EA5E9},
		{"Moradia", false, 0xFF10B981},
		{"Saúde", false, 0xFFEF4444},
		{"Lazer", false, 0xFFF59E0B},
		{"Educação", false, 0xFF6366F1},
		{"Assinaturas", false, 0xFFEC4899},
		{"Compras", false, 0xFF14B8A6},
		{"Outros", false, 0xFF64748B},
		{"Salário", true, 0xFF15803D},
		{"Freelance", true, 0xFF0284C7},
		{"Investimentos", true, 0xFF7C3AED},
	}
	for i, cat := range defaults {
		id := fmt.Sprintf("cat_%s_%d", userID, i)
		_, _ = pool.Exec(ctx, `
			INSERT INTO categories (id, user_id, name, is_income, color_value)
			VALUES ($1, $2, $3, $4, $5) ON CONFLICT DO NOTHING
		`, id, userID, cat.name, cat.isIncome, cat.color)
	}
}

func (h *Handler) Register(c *gin.Context) {
	var req struct {
		Name     string `json:"name" binding:"required,min=1"`
		Email    string `json:"email" binding:"required,email"`
		Password string `json:"password" binding:"required,min=6"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid registration payload."})
		return
	}

	email := strings.ToLower(strings.TrimSpace(req.Email))
	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to process password."})
		return
	}

	userID := fmt.Sprintf("usr_%d", time.Now().UnixNano())
	ctx := c.Request.Context()

	_, err = h.pool.Exec(ctx, `
		INSERT INTO users (id, name, email, password_hash, is_guest)
		VALUES ($1, $2, $3, $4, FALSE)
	`, userID, strings.TrimSpace(req.Name), email, string(hash))
	if err != nil {
		c.JSON(http.StatusConflict, gin.H{"error": "Email already registered."})
		return
	}

	_, _ = h.pool.Exec(ctx, `INSERT INTO notification_preferences (user_id) VALUES ($1)`, userID)
	seedDefaultCategories(ctx, h.pool, userID)

	token, err := middleware.GenerateToken(userID, h.jwtSecret)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to generate token."})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"token": token,
		"user": gin.H{
			"id":    userID,
			"name":  strings.TrimSpace(req.Name),
			"email": email,
		},
	})
}

func (h *Handler) Login(c *gin.Context) {
	var req struct {
		Email    string `json:"email" binding:"required,email"`
		Password string `json:"password" binding:"required"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid credentials payload."})
		return
	}

	email := strings.ToLower(strings.TrimSpace(req.Email))
	var userID, name, hash string
	err := h.pool.QueryRow(c.Request.Context(), `
		SELECT id, name, password_hash FROM users WHERE email = $1
	`, email).Scan(&userID, &name, &hash)
	if err != nil {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "Invalid credentials."})
		return
	}

	if err := bcrypt.CompareHashAndPassword([]byte(hash), []byte(req.Password)); err != nil {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "Invalid credentials."})
		return
	}

	token, err := middleware.GenerateToken(userID, h.jwtSecret)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to generate token."})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"token": token,
		"user": gin.H{
			"id":    userID,
			"name":  name,
			"email": email,
		},
	})
}

func (h *Handler) Guest(c *gin.Context) {
	ctx := c.Request.Context()
	guestEmail := "guest@nexo.local"
	var userID, name string
	err := h.pool.QueryRow(ctx, `SELECT id, name FROM users WHERE email = $1`, guestEmail).Scan(&userID, &name)
	if err != nil {
		userID = fmt.Sprintf("usr_guest_%d", time.Now().UnixNano())
		name = "Visitante"
		hash, _ := bcrypt.GenerateFromPassword([]byte("guest-local"), bcrypt.MinCost)
		_, err = h.pool.Exec(ctx, `
			INSERT INTO users (id, name, email, password_hash, is_guest)
			VALUES ($1, $2, $3, $4, TRUE)
		`, userID, name, guestEmail, string(hash))
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to initialize guest user."})
			return
		}
		_, _ = h.pool.Exec(ctx, `INSERT INTO notification_preferences (user_id) VALUES ($1)`, userID)
		seedDefaultCategories(ctx, h.pool, userID)
	}

	token, err := middleware.GenerateToken(userID, h.jwtSecret)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to generate token."})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"token": token,
		"user": gin.H{
			"id":       userID,
			"name":     name,
			"email":    guestEmail,
			"is_guest": true,
		},
	})
}

func (h *Handler) Me(c *gin.Context) {
	userID := middleware.GetUserID(c)
	ctx := c.Request.Context()

	var name, email string
	var isGuest, allowFeedback bool
	var initialBal, incomeGoal int64
	err := h.pool.QueryRow(ctx, `
		SELECT name, email, is_guest, initial_balance_cents, monthly_income_goal_cents, allow_ai_feedback
		FROM users WHERE id = $1
	`, userID).Scan(&name, &email, &isGuest, &initialBal, &incomeGoal, &allowFeedback)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "User not found."})
		return
	}

	var enabled, notifyDue, notifyOverdue bool
	var morningTime string
	var daysBefore int
	err = h.pool.QueryRow(ctx, `
		SELECT enabled, default_morning_time, days_before_due, notify_on_due_date, notify_overdue
		FROM notification_preferences WHERE user_id = $1
	`, userID).Scan(&enabled, &morningTime, &daysBefore, &notifyDue, &notifyOverdue)
	if err != nil {
		enabled = true
		morningTime = "06:00"
		daysBefore = 3
		notifyDue = true
		notifyOverdue = true
	}

	c.JSON(http.StatusOK, gin.H{
		"user": gin.H{
			"id":                        userID,
			"name":                      name,
			"email":                     email,
			"is_guest":                  isGuest,
			"initial_balance_cents":     initialBal,
			"monthly_income_goal_cents": incomeGoal,
			"allow_ai_feedback":         allowFeedback,
		},
		"notification_preferences": gin.H{
			"enabled":              enabled,
			"default_morning_time": morningTime,
			"days_before_due":      daysBefore,
			"notify_on_due_date":   notifyDue,
			"notify_overdue":       notifyOverdue,
		},
	})
}

func (h *Handler) UpdateProfile(c *gin.Context) {
	userID := middleware.GetUserID(c)
	var req struct {
		Name                  string `json:"name" binding:"required"`
		Email                 string `json:"email" binding:"required,email"`
		MonthlyIncomeGoalCents int64 `json:"monthly_income_goal_cents"`
		AllowAiFeedback       bool   `json:"allow_ai_feedback"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid profile payload."})
		return
	}

	_, err := h.pool.Exec(c.Request.Context(), `
		UPDATE users SET name = $1, email = $2, monthly_income_goal_cents = $3, allow_ai_feedback = $4
		WHERE id = $5
	`, req.Name, strings.ToLower(req.Email), req.MonthlyIncomeGoalCents, req.AllowAiFeedback, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update profile."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "updated"})
}

func (h *Handler) UpdateInitialBalance(c *gin.Context) {
	userID := middleware.GetUserID(c)
	var req struct {
		InitialBalanceCents int64 `json:"initial_balance_cents"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid balance payload."})
		return
	}

	_, err := h.pool.Exec(c.Request.Context(), `
		UPDATE users SET initial_balance_cents = $1 WHERE id = $2
	`, req.InitialBalanceCents, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update initial balance."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"initial_balance_cents": req.InitialBalanceCents})
}

func (h *Handler) UpdateNotifications(c *gin.Context) {
	userID := middleware.GetUserID(c)
	var req struct {
		Enabled            bool   `json:"enabled"`
		DefaultMorningTime string `json:"default_morning_time" binding:"required"`
		DaysBeforeDue      int    `json:"days_before_due"`
		NotifyOnDueDate    bool   `json:"notify_on_due_date"`
		NotifyOverdue      bool   `json:"notify_overdue"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid notification preferences payload."})
		return
	}

	_, err := h.pool.Exec(c.Request.Context(), `
		INSERT INTO notification_preferences (user_id, enabled, default_morning_time, days_before_due, notify_on_due_date, notify_overdue)
		VALUES ($1, $2, $3, $4, $5, $6)
		ON CONFLICT (user_id) DO UPDATE SET
			enabled = EXCLUDED.enabled,
			default_morning_time = EXCLUDED.default_morning_time,
			days_before_due = EXCLUDED.days_before_due,
			notify_on_due_date = EXCLUDED.notify_on_due_date,
			notify_overdue = EXCLUDED.notify_overdue
	`, userID, req.Enabled, req.DefaultMorningTime, req.DaysBeforeDue, req.NotifyOnDueDate, req.NotifyOverdue)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update notification preferences."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "updated"})
}

func (h *Handler) ClearAllData(c *gin.Context) {
	userID := middleware.GetUserID(c)
	ctx := c.Request.Context()
	tx, err := h.pool.Begin(ctx)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to start transaction."})
		return
	}
	defer tx.Rollback(ctx)

	for _, stmt := range []string{
		"DELETE FROM transactions WHERE user_id = $1",
		"DELETE FROM card_installments WHERE user_id = $1",
		"DELETE FROM paid_invoices WHERE user_id = $1",
		"DELETE FROM bill_obligations WHERE user_id = $1",
		"DELETE FROM agenda_events WHERE user_id = $1",
		"DELETE FROM todo_tasks WHERE user_id = $1",
		"DELETE FROM assistant_feedback WHERE user_id = $1",
		"UPDATE users SET initial_balance_cents = 0 WHERE id = $1",
	} {
		if _, err := tx.Exec(ctx, stmt, userID); err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to clear user records."})
			return
		}
	}

	if err := tx.Commit(ctx); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to commit data clearance."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "cleared"})
}
