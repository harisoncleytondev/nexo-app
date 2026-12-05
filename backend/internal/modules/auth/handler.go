package auth

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"strings"
	"sync"
	"time"

	"nexo-backend/internal/middleware"

	"github.com/gin-gonic/gin"
	"github.com/jackc/pgx/v5/pgxpool"
	"golang.org/x/crypto/bcrypt"
)

type Handler struct {
	pool               *pgxpool.Pool
	jwtSecret          string
	maxRegisteredUsers int
}

func NewHandler(pool *pgxpool.Pool, jwtSecret string, maxRegisteredUsers int) *Handler {
	return &Handler{
		pool:               pool,
		jwtSecret:          jwtSecret,
		maxRegisteredUsers: maxRegisteredUsers,
	}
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
	ctx := c.Request.Context()

	var currentUsers int
	if err := h.pool.QueryRow(ctx, `SELECT COUNT(*) FROM users WHERE is_guest = FALSE`).Scan(&currentUsers); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to check user limit."})
		return
	}
	if currentUsers >= h.maxRegisteredUsers {
		c.JSON(http.StatusForbidden, gin.H{
			"error": fmt.Sprintf("Registration limit reached: maximum of %d accounts allowed.", h.maxRegisteredUsers),
		})
		return
	}

	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to process password."})
		return
	}

	userID := fmt.Sprintf("usr_%d", time.Now().UnixNano())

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

	var name, email, themeMode string
	var isGuest, allowFeedback bool
	var initialBal, incomeGoal int64
	err := h.pool.QueryRow(ctx, `
		SELECT name, email, is_guest, initial_balance_cents, monthly_income_goal_cents, allow_ai_feedback, theme_mode
		FROM users WHERE id = $1
	`, userID).Scan(&name, &email, &isGuest, &initialBal, &incomeGoal, &allowFeedback, &themeMode)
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
			"theme_mode":                themeMode,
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

func (h *Handler) UpdateTheme(c *gin.Context) {
	userID := middleware.GetUserID(c)
	var req struct {
		ThemeMode string `json:"theme_mode" binding:"required"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid theme payload."})
		return
	}
	mode := strings.ToLower(strings.TrimSpace(req.ThemeMode))
	if mode != "light" && mode != "dark" && mode != "system" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid theme mode."})
		return
	}

	_, err := h.pool.Exec(c.Request.Context(), `
		UPDATE users SET theme_mode = $1 WHERE id = $2
	`, mode, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update theme mode."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"theme_mode": mode})
}

func (h *Handler) RefreshToken(c *gin.Context) {
	userID := middleware.GetUserID(c)
	token, err := middleware.GenerateToken(userID, h.jwtSecret)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to refresh token."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"token": token})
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

// Bootstrap returns all initial user state in a single HTTP roundtrip using parallel pgx queries.
func (h *Handler) Bootstrap(c *gin.Context) {
	userID := middleware.GetUserID(c)
	ctx := c.Request.Context()

	var (
		userData       gin.H
		notifData      gin.H
		categories     = []gin.H{}
		txList         = []gin.H{}
		billsList      = []gin.H{}
		cardsList      = []gin.H{}
		instList       = []gin.H{}
		paidKeys       = []string{}
		eventsList     = []gin.H{}
		tasksList      = []gin.H{}
		wg             sync.WaitGroup
		firstErr       error
		errMu          sync.Mutex
	)

	setErr := func(err error) {
		if err != nil {
			errMu.Lock()
			if firstErr == nil {
				firstErr = err
			}
			errMu.Unlock()
		}
	}

	wg.Add(8)

	go func() {
		defer wg.Done()
		var name, email, themeMode string
		var isGuest, allowFeedback bool
		var initialBal, incomeGoal int64
		err := h.pool.QueryRow(ctx, `
			SELECT name, email, is_guest, initial_balance_cents, monthly_income_goal_cents, allow_ai_feedback, theme_mode
			FROM users WHERE id = $1
		`, userID).Scan(&name, &email, &isGuest, &initialBal, &incomeGoal, &allowFeedback, &themeMode)
		if err != nil {
			setErr(err)
			return
		}
		userData = gin.H{
			"id":                        userID,
			"name":                      name,
			"email":                     email,
			"is_guest":                  isGuest,
			"initial_balance_cents":     initialBal,
			"monthly_income_goal_cents": incomeGoal,
			"allow_ai_feedback":         allowFeedback,
			"theme_mode":                themeMode,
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
		notifData = gin.H{
			"enabled":              enabled,
			"default_morning_time": morningTime,
			"days_before_due":      daysBefore,
			"notify_on_due_date":   notifyDue,
			"notify_overdue":       notifyOverdue,
		}
	}()

	go func() {
		defer wg.Done()
		rows, err := h.pool.Query(ctx, `SELECT id, name, is_income, color_value FROM categories WHERE user_id = $1 ORDER BY name`, userID)
		if err != nil {
			setErr(err)
			return
		}
		defer rows.Close()
		for rows.Next() {
			var id, name string
			var isIncome bool
			var color int64
			if rows.Scan(&id, &name, &isIncome, &color) == nil {
				categories = append(categories, gin.H{"id": id, "name": name, "is_income": isIncome, "color_value": color})
			}
		}
	}()

	go func() {
		defer wg.Done()
		rows, err := h.pool.Query(ctx, `
			SELECT id, title, category, amount_cents, type, payment_method, credit_card_id, linked_invoice_key, tx_date, notes
			FROM transactions WHERE user_id = $1 ORDER BY tx_date DESC, created_at DESC
		`, userID)
		if err != nil {
			setErr(err)
			return
		}
		defer rows.Close()
		for rows.Next() {
			var id, title, category, txType, paymentMethod, notes string
			var amountCents int64
			var creditCardID, linkedInv *string
			var txDate time.Time
			if rows.Scan(&id, &title, &category, &amountCents, &txType, &paymentMethod, &creditCardID, &linkedInv, &txDate, &notes) == nil {
				txList = append(txList, gin.H{
					"id": id, "title": title, "category": category, "amount_cents": amountCents,
					"type": txType, "payment_method": paymentMethod, "credit_card_id": creditCardID,
					"linked_invoice_key": linkedInv, "date": txDate.Format("2006-01-02"), "notes": notes,
				})
			}
		}
	}()

	go func() {
		defer wg.Done()
		rows, err := h.pool.Query(ctx, `
			SELECT id, title, amount_cents, due_date, category, is_recurring, recurring_day, is_active, status, linked_transaction_id
			FROM bill_obligations WHERE user_id = $1 ORDER BY due_date ASC
		`, userID)
		if err != nil {
			setErr(err)
			return
		}
		defer rows.Close()
		for rows.Next() {
			var id, title, category, status string
			var amountCents int64
			var dueDate time.Time
			var isRecurring, isActive bool
			var recurringDay int
			var linkedTx *string
			if rows.Scan(&id, &title, &amountCents, &dueDate, &category, &isRecurring, &recurringDay, &isActive, &status, &linkedTx) == nil {
				billsList = append(billsList, gin.H{
					"id": id, "title": title, "amount_cents": amountCents, "due_date": dueDate.Format("2006-01-02"),
					"category": category, "is_recurring": isRecurring, "recurring_day": recurringDay,
					"is_active": isActive, "status": status, "linked_transaction_id": linkedTx,
				})
			}
		}
	}()

	go func() {
		defer wg.Done()
		rows, err := h.pool.Query(ctx, `SELECT id, name, limit_cents, closing_day, due_day FROM credit_cards WHERE user_id = $1 ORDER BY name`, userID)
		if err != nil {
			setErr(err)
			return
		}
		defer rows.Close()
		for rows.Next() {
			var id, name string
			var limitCents int64
			var closingDay, dueDay int
			if rows.Scan(&id, &name, &limitCents, &closingDay, &dueDay) == nil {
				cardsList = append(cardsList, gin.H{"id": id, "name": name, "limit_cents": limitCents, "closing_day": closingDay, "due_day": dueDay})
			}
		}
	}()

	go func() {
		defer wg.Done()
		rows, err := h.pool.Query(ctx, `
			SELECT id, purchase_id, card_id, description, category, installment_number, total_installments, amount_cents, competence_date, invoice_year, invoice_month
			FROM card_installments WHERE user_id = $1 ORDER BY invoice_year, invoice_month, competence_date
		`, userID)
		if err != nil {
			setErr(err)
			return
		}
		defer rows.Close()
		for rows.Next() {
			var id, purchaseID, cardID, desc, cat string
			var instNum, totalInst, invYear, invMonth int
			var amountCents int64
			var compDate time.Time
			if rows.Scan(&id, &purchaseID, &cardID, &desc, &cat, &instNum, &totalInst, &amountCents, &compDate, &invYear, &invMonth) == nil {
				instList = append(instList, gin.H{
					"id": id, "purchase_id": purchaseID, "card_id": cardID, "description": desc, "category": cat,
					"installment_number": instNum, "total_installments": totalInst, "amount_cents": amountCents,
					"competence_date": compDate.Format("2006-01-02"), "invoice_year": invYear, "invoice_month": invMonth,
				})
			}
		}

		paidRows, err := h.pool.Query(ctx, `SELECT invoice_key FROM paid_invoices WHERE user_id = $1`, userID)
		if err == nil {
			defer paidRows.Close()
			for paidRows.Next() {
				var k string
				if paidRows.Scan(&k) == nil {
					paidKeys = append(paidKeys, k)
				}
			}
		}
	}()

	go func() {
		defer wg.Done()
		rows, err := h.pool.Query(ctx, `SELECT id, title, event_date, event_time, description, recurrence, custom_schedule FROM agenda_events WHERE user_id = $1 ORDER BY event_date ASC`, userID)
		if err != nil {
			setErr(err)
			return
		}
		defer rows.Close()
		for rows.Next() {
			var id, title, desc, rec string
			var evDate time.Time
			var evTime *string
			var rawSched []byte
			if rows.Scan(&id, &title, &evDate, &evTime, &desc, &rec, &rawSched) == nil {
				var slots []map[string]string
				_ = json.Unmarshal(rawSched, &slots)
				if slots == nil {
					slots = []map[string]string{}
				}
				eventsList = append(eventsList, gin.H{"id": id, "title": title, "date": evDate.Format("2006-01-02"), "time": evTime, "description": desc, "recurrence": rec, "custom_schedule": slots})
			}
		}
	}()

	go func() {
		defer wg.Done()
		rows, err := h.pool.Query(ctx, `SELECT id, title, description, priority, due_date, notify_time, is_done, custom_schedule FROM todo_tasks WHERE user_id = $1`, userID)
		if err != nil {
			setErr(err)
			return
		}
		defer rows.Close()
		for rows.Next() {
			var id, title, desc, pri string
			var due *time.Time
			var nTime *string
			var done bool
			var rawSched []byte
			if rows.Scan(&id, &title, &desc, &pri, &due, &nTime, &done, &rawSched) == nil {
				var dueStr *string
				if due != nil {
					s := due.Format("2006-01-02")
					dueStr = &s
				}
				var slots []map[string]string
				_ = json.Unmarshal(rawSched, &slots)
				if slots == nil {
					slots = []map[string]string{}
				}
				tasksList = append(tasksList, gin.H{"id": id, "title": title, "description": desc, "priority": pri, "due_date": dueStr, "notify_time": nTime, "is_done": done, "custom_schedule": slots})
			}
		}
	}()

	wg.Wait()
	if firstErr != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to load bootstrap state."})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"user":                     userData,
		"notification_preferences": notifData,
		"categories":               categories,
		"transactions":             txList,
		"bills":                    billsList,
		"cards": gin.H{
			"cards":             cardsList,
			"installments":      instList,
			"paid_invoice_keys": paidKeys,
		},
		"events": eventsList,
		"tasks":  tasksList,
	})
}
