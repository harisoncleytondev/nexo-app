package bills

import (
	"fmt"
	"net/http"
	"time"

	"nexo-backend/internal/middleware"

	"github.com/gin-gonic/gin"
	"github.com/jackc/pgx/v5/pgxpool"
)

type Handler struct {
	pool *pgxpool.Pool
}

func NewHandler(pool *pgxpool.Pool) *Handler {
	return &Handler{pool: pool}
}

func (h *Handler) List(c *gin.Context) {
	userID := middleware.GetUserID(c)
	rows, err := h.pool.Query(c.Request.Context(), `
		SELECT id, title, amount_cents, due_date, category, is_recurring, recurring_day, is_active, status, paid_at, linked_transaction_id
		FROM bill_obligations WHERE user_id = $1 ORDER BY due_date ASC
	`, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to list bills."})
		return
	}
	defer rows.Close()

	list := []gin.H{}
	for rows.Next() {
		var id, title, category, status string
		var amountCents int64
		var dueDate time.Time
		var isRecurring, isActive bool
		var recurringDay int
		var paidAt *time.Time
		var linkedTx *string
		if err := rows.Scan(&id, &title, &amountCents, &dueDate, &category, &isRecurring, &recurringDay, &isActive, &status, &paidAt, &linkedTx); err == nil {
			list = append(list, gin.H{
				"id":                    id,
				"title":                 title,
				"amount_cents":          amountCents,
				"due_date":              dueDate.Format("2006-01-02"),
				"category":              category,
				"is_recurring":          isRecurring,
				"recurring_day":         recurringDay,
				"is_active":             isActive,
				"status":                status,
				"linked_transaction_id": linkedTx,
			})
		}
	}
	c.JSON(http.StatusOK, list)
}

func (h *Handler) Create(c *gin.Context) {
	userID := middleware.GetUserID(c)
	var req struct {
		Title        string `json:"title" binding:"required"`
		AmountCents  int64  `json:"amount_cents" binding:"required,gt=0"`
		DueDate      string `json:"due_date" binding:"required"`
		Category     string `json:"category" binding:"required"`
		IsRecurring  bool   `json:"is_recurring"`
		RecurringDay int    `json:"recurring_day"`
		IsActive     bool   `json:"is_active"`
		Status       string `json:"status"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid bill payload."})
		return
	}
	dueDate, err := time.Parse("2006-01-02", req.DueDate)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid due_date format; expected YYYY-MM-DD."})
		return
	}
	if req.Status == "" {
		req.Status = "pending"
	}
	if req.RecurringDay == 0 {
		req.RecurringDay = dueDate.Day()
	}

	id := fmt.Sprintf("bill_%d", time.Now().UnixNano())
	_, err = h.pool.Exec(c.Request.Context(), `
		INSERT INTO bill_obligations (id, user_id, title, amount_cents, due_date, category, is_recurring, recurring_day, is_active, status)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
	`, id, userID, req.Title, req.AmountCents, dueDate, req.Category, req.IsRecurring, req.RecurringDay, req.IsActive, req.Status)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create bill."})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"id":            id,
		"title":         req.Title,
		"amount_cents":  req.AmountCents,
		"due_date":      dueDate.Format("2006-01-02"),
		"category":      req.Category,
		"is_recurring":  req.IsRecurring,
		"recurring_day": req.RecurringDay,
		"is_active":     req.IsActive,
		"status":        req.Status,
	})
}

func (h *Handler) Update(c *gin.Context) {
	userID := middleware.GetUserID(c)
	billID := c.Param("id")
	var req struct {
		Title        string `json:"title" binding:"required"`
		AmountCents  int64  `json:"amount_cents" binding:"required,gt=0"`
		DueDate      string `json:"due_date" binding:"required"`
		Category     string `json:"category" binding:"required"`
		IsRecurring  bool   `json:"is_recurring"`
		RecurringDay int    `json:"recurring_day"`
		IsActive     bool   `json:"is_active"`
		Status       string `json:"status" binding:"required"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid bill payload."})
		return
	}
	dueDate, err := time.Parse("2006-01-02", req.DueDate)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid due_date format."})
		return
	}

	cmd, err := h.pool.Exec(c.Request.Context(), `
		UPDATE bill_obligations
		SET title = $1, amount_cents = $2, due_date = $3, category = $4, is_recurring = $5, recurring_day = $6, is_active = $7, status = $8
		WHERE id = $9 AND user_id = $10
	`, req.Title, req.AmountCents, dueDate, req.Category, req.IsRecurring, req.RecurringDay, req.IsActive, req.Status, billID, userID)
	if err != nil || cmd.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Bill not found."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "updated"})
}

func (h *Handler) ToggleActive(c *gin.Context) {
	userID := middleware.GetUserID(c)
	billID := c.Param("id")
	var req struct {
		IsActive bool `json:"is_active"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid toggle payload."})
		return
	}
	cmd, err := h.pool.Exec(c.Request.Context(), `
		UPDATE bill_obligations SET is_active = $1 WHERE id = $2 AND user_id = $3
	`, req.IsActive, billID, userID)
	if err != nil || cmd.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Bill not found."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"is_active": req.IsActive})
}

func (h *Handler) Pay(c *gin.Context) {
	userID := middleware.GetUserID(c)
	billID := c.Param("id")
	ctx := c.Request.Context()

	tx, err := h.pool.Begin(ctx)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to start payment transaction."})
		return
	}
	defer tx.Rollback(ctx)

	var title, category, status string
	var amountCents int64
	err = tx.QueryRow(ctx, `
		SELECT title, category, amount_cents, status FROM bill_obligations
		WHERE id = $1 AND user_id = $2 FOR UPDATE
	`, billID, userID).Scan(&title, &category, &amountCents, &status)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Bill not found."})
		return
	}
	if status == "paid" {
		c.JSON(http.StatusConflict, gin.H{"error": "Bill is already paid."})
		return
	}

	txID := fmt.Sprintf("tx_bill_%d", time.Now().UnixNano())
	now := time.Now()
	_, err = tx.Exec(ctx, `
		INSERT INTO transactions (id, user_id, title, category, amount_cents, type, payment_method, tx_date, notes)
		VALUES ($1, $2, $3, $4, $5, 'expense', 'Saldo Nexo', $6, 'Pagamento de conta a pagar')
	`, txID, userID, title, category, amountCents, now)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to record payment transaction."})
		return
	}

	_, err = tx.Exec(ctx, `
		UPDATE bill_obligations SET status = 'paid', paid_at = $1, linked_transaction_id = $2
		WHERE id = $3 AND user_id = $4
	`, now, txID, billID, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update bill status."})
		return
	}

	if err := tx.Commit(ctx); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to commit bill payment."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "paid", "linked_transaction_id": txID})
}

func (h *Handler) Delete(c *gin.Context) {
	userID := middleware.GetUserID(c)
	billID := c.Param("id")
	cmd, err := h.pool.Exec(c.Request.Context(), `
		DELETE FROM bill_obligations WHERE id = $1 AND user_id = $2
	`, billID, userID)
	if err != nil || cmd.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Bill not found."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "deleted"})
}

func (h *Handler) Unpay(c *gin.Context) {
	userID := middleware.GetUserID(c)
	billID := c.Param("id")
	ctx := c.Request.Context()

	tx, err := h.pool.Begin(ctx)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to start unpay transaction."})
		return
	}
	defer tx.Rollback(ctx)

	var status string
	var dueDate time.Time
	var linkedTxID *string
	err = tx.QueryRow(ctx, `
		SELECT status, due_date, linked_transaction_id FROM bill_obligations
		WHERE id = $1 AND user_id = $2 FOR UPDATE
	`, billID, userID).Scan(&status, &dueDate, &linkedTxID)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Bill not found."})
		return
	}
	if status != "paid" {
		c.JSON(http.StatusOK, gin.H{"status": status})
		return
	}

	if linkedTxID != nil && *linkedTxID != "" {
		_, _ = tx.Exec(ctx, `DELETE FROM transactions WHERE id = $1 AND user_id = $2`, *linkedTxID, userID)
	}

	today := time.Now().Truncate(24 * time.Hour)
	newStatus := "pending"
	if dueDate.Before(today) {
		newStatus = "overdue"
	}

	_, err = tx.Exec(ctx, `
		UPDATE bill_obligations SET status = $1, paid_at = NULL, linked_transaction_id = NULL
		WHERE id = $2 AND user_id = $3
	`, newStatus, billID, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to revert bill status."})
		return
	}

	if err := tx.Commit(ctx); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to commit bill unpay."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": newStatus})
}
