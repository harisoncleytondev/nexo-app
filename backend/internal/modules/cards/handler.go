package cards

import (
	"fmt"
	"net/http"
	"strings"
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
	ctx := c.Request.Context()

	cardRows, err := h.pool.Query(ctx, `
		SELECT id, name, limit_cents, closing_day, due_day FROM credit_cards WHERE user_id = $1 ORDER BY name
	`, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to list credit cards."})
		return
	}
	defer cardRows.Close()

	cards := []gin.H{}
	for cardRows.Next() {
		var id, name string
		var limitCents int64
		var closingDay, dueDay int
		if err := cardRows.Scan(&id, &name, &limitCents, &closingDay, &dueDay); err == nil {
			cards = append(cards, gin.H{
				"id":          id,
				"name":        name,
				"limit_cents": limitCents,
				"closing_day": closingDay,
				"due_day":     dueDay,
			})
		}
	}

	instRows, err := h.pool.Query(ctx, `
		SELECT id, purchase_id, card_id, description, category, installment_number, total_installments, amount_cents, competence_date, invoice_year, invoice_month
		FROM card_installments WHERE user_id = $1 ORDER BY invoice_year, invoice_month, competence_date
	`, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to list card installments."})
		return
	}
	defer instRows.Close()

	installments := []gin.H{}
	for instRows.Next() {
		var id, purchaseID, cardID, desc, cat string
		var instNum, totalInst, invYear, invMonth int
		var amountCents int64
		var compDate time.Time
		if err := instRows.Scan(&id, &purchaseID, &cardID, &desc, &cat, &instNum, &totalInst, &amountCents, &compDate, &invYear, &invMonth); err == nil {
			installments = append(installments, gin.H{
				"id":                 id,
				"purchase_id":        purchaseID,
				"card_id":            cardID,
				"description":        desc,
				"category":           cat,
				"installment_number": instNum,
				"total_installments": totalInst,
				"amount_cents":       amountCents,
				"competence_date":    compDate.Format("2006-01-02"),
				"invoice_year":       invYear,
				"invoice_month":      invMonth,
			})
		}
	}

	paidRows, err := h.pool.Query(ctx, `SELECT invoice_key FROM paid_invoices WHERE user_id = $1`, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to list paid invoices."})
		return
	}
	defer paidRows.Close()

	paidKeys := []string{}
	for paidRows.Next() {
		var key string
		if err := paidRows.Scan(&key); err == nil {
			paidKeys = append(paidKeys, key)
		}
	}

	c.JSON(http.StatusOK, gin.H{
		"cards":             cards,
		"installments":      installments,
		"paid_invoice_keys": paidKeys,
	})
}

func (h *Handler) Create(c *gin.Context) {
	userID := middleware.GetUserID(c)
	var req struct {
		Name       string `json:"name" binding:"required"`
		LimitCents int64  `json:"limit_cents" binding:"required,gt=0"`
		ClosingDay int    `json:"closing_day" binding:"required,min=1,max=28"`
		DueDay     int    `json:"due_day" binding:"required,min=1,max=28"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid credit card payload."})
		return
	}
	id := fmt.Sprintf("card_%d", time.Now().UnixNano())
	_, err := h.pool.Exec(c.Request.Context(), `
		INSERT INTO credit_cards (id, user_id, name, limit_cents, closing_day, due_day)
		VALUES ($1, $2, $3, $4, $5, $6)
	`, id, userID, req.Name, req.LimitCents, req.ClosingDay, req.DueDay)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create credit card."})
		return
	}
	c.JSON(http.StatusCreated, gin.H{
		"id":          id,
		"name":        req.Name,
		"limit_cents": req.LimitCents,
		"closing_day": req.ClosingDay,
		"due_day":     req.DueDay,
	})
}

func (h *Handler) Update(c *gin.Context) {
	userID := middleware.GetUserID(c)
	cardID := c.Param("id")
	var req struct {
		Name       string `json:"name" binding:"required"`
		LimitCents int64  `json:"limit_cents" binding:"required,gt=0"`
		ClosingDay int    `json:"closing_day" binding:"required,min=1,max=28"`
		DueDay     int    `json:"due_day" binding:"required,min=1,max=28"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid credit card payload."})
		return
	}
	cmd, err := h.pool.Exec(c.Request.Context(), `
		UPDATE credit_cards SET name = $1, limit_cents = $2, closing_day = $3, due_day = $4
		WHERE id = $5 AND user_id = $6
	`, req.Name, req.LimitCents, req.ClosingDay, req.DueDay, cardID, userID)
	if err != nil || cmd.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Credit card not found."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "updated"})
}

func (h *Handler) Delete(c *gin.Context) {
	userID := middleware.GetUserID(c)
	cardID := c.Param("id")
	cmd, err := h.pool.Exec(c.Request.Context(), `
		DELETE FROM credit_cards WHERE id = $1 AND user_id = $2
	`, cardID, userID)
	if err != nil || cmd.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Credit card not found."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "deleted"})
}

func (h *Handler) AddPurchase(c *gin.Context) {
	userID := middleware.GetUserID(c)
	cardID := c.Param("id")
	var req struct {
		Description      string `json:"description" binding:"required"`
		Category         string `json:"category" binding:"required"`
		TotalAmountCents int64  `json:"total_amount_cents" binding:"required,gt=0"`
		Installments     int    `json:"installments" binding:"required,min=1,max=24"`
		PurchaseDate     string `json:"purchase_date" binding:"required"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid purchase payload."})
		return
	}
	purchaseDate, err := time.Parse("2006-01-02", req.PurchaseDate)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid purchase_date format."})
		return
	}

	ctx := c.Request.Context()
	var closingDay int
	err = h.pool.QueryRow(ctx, `SELECT closing_day FROM credit_cards WHERE id = $1 AND user_id = $2`, cardID, userID).Scan(&closingDay)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Credit card not found."})
		return
	}

	tx, err := h.pool.Begin(ctx)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to begin purchase transaction."})
		return
	}
	defer tx.Rollback(ctx)

	purchaseID := fmt.Sprintf("pur_%d", time.Now().UnixNano())
	base := req.TotalAmountCents / int64(req.Installments)
	remainder := req.TotalAmountCents % int64(req.Installments)
	monthOffset := 0
	if purchaseDate.Day() >= closingDay {
		monthOffset = 1
	}

	for i := 0; i < req.Installments; i++ {
		targetDate := time.Date(purchaseDate.Year(), purchaseDate.Month()+time.Month(monthOffset+i), 1, 0, 0, 0, 0, time.UTC)
		instCents := base
		if i == 0 {
			instCents += remainder
		}
		desc := req.Description
		if req.Installments > 1 {
			desc = fmt.Sprintf("%s (%d/%d)", req.Description, i+1, req.Installments)
		}
		instID := fmt.Sprintf("%s_%d", purchaseID, i)
		_, err = tx.Exec(ctx, `
			INSERT INTO card_installments (id, user_id, purchase_id, card_id, description, category, installment_number, total_installments, amount_cents, competence_date, invoice_year, invoice_month)
			VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)
		`, instID, userID, purchaseID, cardID, desc, req.Category, i+1, req.Installments, instCents, purchaseDate, targetDate.Year(), int(targetDate.Month()))
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to store card installment."})
			return
		}
	}

	if err := tx.Commit(ctx); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to commit card purchase."})
		return
	}
	c.JSON(http.StatusCreated, gin.H{"purchase_id": purchaseID})
}

func (h *Handler) UpdateInstallment(c *gin.Context) {
	userID := middleware.GetUserID(c)
	instID := c.Param("id")
	var req struct {
		Description string `json:"description" binding:"required"`
		Category    string `json:"category" binding:"required"`
		AmountCents int64  `json:"amount_cents" binding:"required,gt=0"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid installment payload."})
		return
	}
	cmd, err := h.pool.Exec(c.Request.Context(), `
		UPDATE card_installments SET description = $1, category = $2, amount_cents = $3
		WHERE id = $4 AND user_id = $5
	`, req.Description, req.Category, req.AmountCents, instID, userID)
	if err != nil || cmd.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Installment not found."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "updated"})
}

func (h *Handler) DeleteInstallment(c *gin.Context) {
	userID := middleware.GetUserID(c)
	instID := c.Param("id")
	cmd, err := h.pool.Exec(c.Request.Context(), `
		DELETE FROM card_installments WHERE id = $1 AND user_id = $2
	`, instID, userID)
	if err != nil || cmd.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Installment not found."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "deleted"})
}

func (h *Handler) PayInvoice(c *gin.Context) {
	userID := middleware.GetUserID(c)
	invoiceKey := c.Param("key")
	// Format: <cardId>_<YYYY>_<MM>
	lastUnderscore := strings.LastIndex(invoiceKey, "_")
	if lastUnderscore <= 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid invoice key."})
		return
	}
	secondLast := strings.LastIndex(invoiceKey[:lastUnderscore], "_")
	if secondLast <= 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid invoice key."})
		return
	}
	cardID := invoiceKey[:secondLast]
	var year, month int
	_, _ = fmt.Sscanf(invoiceKey[secondLast+1:], "%d_%d", &year, &month)

	ctx := c.Request.Context()
	tx, err := h.pool.Begin(ctx)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to start invoice payment."})
		return
	}
	defer tx.Rollback(ctx)

	var alreadyPaid int
	_ = tx.QueryRow(ctx, `SELECT COUNT(*) FROM paid_invoices WHERE user_id = $1 AND invoice_key = $2`, userID, invoiceKey).Scan(&alreadyPaid)
	if alreadyPaid > 0 {
		c.JSON(http.StatusConflict, gin.H{"error": "Invoice already paid."})
		return
	}

	var cardName string
	if err := tx.QueryRow(ctx, `SELECT name FROM credit_cards WHERE id = $1 AND user_id = $2`, cardID, userID).Scan(&cardName); err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Credit card not found."})
		return
	}

	var totalCents int64
	err = tx.QueryRow(ctx, `
		SELECT COALESCE(SUM(amount_cents), 0) FROM card_installments
		WHERE user_id = $1 AND card_id = $2 AND invoice_year = $3 AND invoice_month = $4
	`, userID, cardID, year, month).Scan(&totalCents)
	if err != nil || totalCents <= 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invoice has no balance to pay."})
		return
	}

	txID := fmt.Sprintf("invpay_%d", time.Now().UnixNano())
	title := fmt.Sprintf("Pagamento Fatura %s (%02d/%d)", cardName, month, year)
	_, err = tx.Exec(ctx, `
		INSERT INTO transactions (id, user_id, title, category, amount_cents, type, payment_method, linked_invoice_key, tx_date)
		VALUES ($1, $2, $3, 'Fatura de Cartão', $4, 'invoicePayment', 'Saldo Nexo', $5, $6)
	`, txID, userID, title, totalCents, invoiceKey, time.Now())
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to record invoice payment transaction."})
		return
	}

	_, err = tx.Exec(ctx, `
		INSERT INTO paid_invoices (user_id, invoice_key, linked_transaction_id) VALUES ($1, $2, $3)
	`, userID, invoiceKey, txID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to mark invoice as paid."})
		return
	}

	if err := tx.Commit(ctx); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to commit invoice payment."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "paid", "linked_transaction_id": txID})
}

func (h *Handler) DeleteInvoice(c *gin.Context) {
	userID := middleware.GetUserID(c)
	invoiceKey := c.Param("key")
	lastUnderscore := strings.LastIndex(invoiceKey, "_")
	if lastUnderscore <= 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid invoice key."})
		return
	}
	secondLast := strings.LastIndex(invoiceKey[:lastUnderscore], "_")
	if secondLast <= 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid invoice key."})
		return
	}
	cardID := invoiceKey[:secondLast]
	var year, month int
	_, _ = fmt.Sscanf(invoiceKey[secondLast+1:], "%d_%d", &year, &month)

	ctx := c.Request.Context()
	_, _ = h.pool.Exec(ctx, `
		DELETE FROM card_installments WHERE user_id = $1 AND card_id = $2 AND invoice_year = $3 AND invoice_month = $4
	`, userID, cardID, year, month)
	_, _ = h.pool.Exec(ctx, `DELETE FROM paid_invoices WHERE user_id = $1 AND invoice_key = $2`, userID, invoiceKey)
	c.JSON(http.StatusOK, gin.H{"status": "deleted"})
}
