package transactions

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

func (h *Handler) ListCategories(c *gin.Context) {
	userID := middleware.GetUserID(c)
	rows, err := h.pool.Query(c.Request.Context(), `
		SELECT id, name, is_income, color_value FROM categories WHERE user_id = $1 ORDER BY name
	`, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to list categories."})
		return
	}
	defer rows.Close()

	list := []gin.H{}
	for rows.Next() {
		var id, name string
		var isIncome bool
		var color int64
		if err := rows.Scan(&id, &name, &isIncome, &color); err == nil {
			list = append(list, gin.H{
				"id":          id,
				"name":        name,
				"is_income":   isIncome,
				"color_value": color,
			})
		}
	}
	c.JSON(http.StatusOK, list)
}

func (h *Handler) CreateCategory(c *gin.Context) {
	userID := middleware.GetUserID(c)
	var req struct {
		Name       string `json:"name" binding:"required"`
		IsIncome   bool   `json:"is_income"`
		ColorValue int64  `json:"color_value"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid category payload."})
		return
	}
	id := fmt.Sprintf("cat_%d", time.Now().UnixNano())
	if req.ColorValue == 0 {
		req.ColorValue = 0xFF6D38E8
	}
	_, err := h.pool.Exec(c.Request.Context(), `
		INSERT INTO categories (id, user_id, name, is_income, color_value) VALUES ($1, $2, $3, $4, $5)
	`, id, userID, req.Name, req.IsIncome, req.ColorValue)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create category."})
		return
	}
	c.JSON(http.StatusCreated, gin.H{
		"id":          id,
		"name":        req.Name,
		"is_income":   req.IsIncome,
		"color_value": req.ColorValue,
	})
}

func (h *Handler) DeleteCategory(c *gin.Context) {
	userID := middleware.GetUserID(c)
	id := c.Param("id")
	res, err := h.pool.Exec(c.Request.Context(), `
		DELETE FROM categories WHERE id = $1 AND user_id = $2
	`, id, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to delete category."})
		return
	}
	if res.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Category not found."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "deleted"})
}

func (h *Handler) List(c *gin.Context) {
	userID := middleware.GetUserID(c)
	rows, err := h.pool.Query(c.Request.Context(), `
		SELECT id, title, category, amount_cents, type, payment_method, credit_card_id, linked_invoice_key, tx_date, notes
		FROM transactions WHERE user_id = $1 ORDER BY tx_date DESC, created_at DESC
	`, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to fetch transactions."})
		return
	}
	defer rows.Close()

	list := []gin.H{}
	for rows.Next() {
		var id, title, category, txType, paymentMethod, notes string
		var amountCents int64
		var creditCardID, linkedInv *string
		var txDate time.Time
		if err := rows.Scan(&id, &title, &category, &amountCents, &txType, &paymentMethod, &creditCardID, &linkedInv, &txDate, &notes); err == nil {
			list = append(list, gin.H{
				"id":                 id,
				"title":              title,
				"category":           category,
				"amount_cents":       amountCents,
				"type":               txType,
				"payment_method":     paymentMethod,
				"credit_card_id":     creditCardID,
				"linked_invoice_key": linkedInv,
				"date":               txDate.Format("2006-01-02"),
				"notes":              notes,
			})
		}
	}
	c.JSON(http.StatusOK, list)
}

func (h *Handler) Create(c *gin.Context) {
	userID := middleware.GetUserID(c)
	var req struct {
		Title         string `json:"title" binding:"required"`
		Category      string `json:"category" binding:"required"`
		AmountCents   int64  `json:"amount_cents" binding:"required,gt=0"`
		Type          string `json:"type" binding:"required,oneof=income expense"`
		PaymentMethod string `json:"payment_method" binding:"required"`
		Date          string `json:"date" binding:"required"`
		Notes         string `json:"notes"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid transaction payload."})
		return
	}

	parsedDate, err := time.Parse("2006-01-02", req.Date)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid date format; expected YYYY-MM-DD."})
		return
	}

	id := fmt.Sprintf("tx_%d", time.Now().UnixNano())
	_, err = h.pool.Exec(c.Request.Context(), `
		INSERT INTO transactions (id, user_id, title, category, amount_cents, type, payment_method, tx_date, notes)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
	`, id, userID, req.Title, req.Category, req.AmountCents, req.Type, req.PaymentMethod, parsedDate, req.Notes)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create transaction."})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"id":             id,
		"title":          req.Title,
		"category":       req.Category,
		"amount_cents":   req.AmountCents,
		"type":           req.Type,
		"payment_method": req.PaymentMethod,
		"date":           parsedDate.Format("2006-01-02"),
		"notes":          req.Notes,
	})
}

func (h *Handler) Update(c *gin.Context) {
	userID := middleware.GetUserID(c)
	txID := c.Param("id")
	var req struct {
		Title         string `json:"title" binding:"required"`
		Category      string `json:"category" binding:"required"`
		AmountCents   int64  `json:"amount_cents" binding:"required,gt=0"`
		Type          string `json:"type" binding:"required,oneof=income expense"`
		PaymentMethod string `json:"payment_method" binding:"required"`
		Date          string `json:"date" binding:"required"`
		Notes         string `json:"notes"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid transaction payload."})
		return
	}

	parsedDate, err := time.Parse("2006-01-02", req.Date)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid date format; expected YYYY-MM-DD."})
		return
	}

	cmd, err := h.pool.Exec(c.Request.Context(), `
		UPDATE transactions
		SET title = $1, category = $2, amount_cents = $3, type = $4, payment_method = $5, tx_date = $6, notes = $7
		WHERE id = $8 AND user_id = $9
	`, req.Title, req.Category, req.AmountCents, req.Type, req.PaymentMethod, parsedDate, req.Notes, txID, userID)
	if err != nil || cmd.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Transaction not found."})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "updated"})
}

func (h *Handler) Delete(c *gin.Context) {
	userID := middleware.GetUserID(c)
	txID := c.Param("id")
	cmd, err := h.pool.Exec(c.Request.Context(), `
		DELETE FROM transactions WHERE id = $1 AND user_id = $2
	`, txID, userID)
	if err != nil || cmd.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Transaction not found."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "deleted"})
}
