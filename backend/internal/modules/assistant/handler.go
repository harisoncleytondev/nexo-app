package assistant

import (
	"fmt"
	"net/http"
	"time"

	"nexo-backend/internal/middleware"

	"github.com/gin-gonic/gin"
	"github.com/jackc/pgx/v5/pgxpool"
)

type Handler struct {
	pool   *pgxpool.Pool
	engine *Engine
}

func NewHandler(pool *pgxpool.Pool, engine *Engine) *Handler {
	return &Handler{pool: pool, engine: engine}
}

func (h *Handler) Infer(c *gin.Context) {
	var req struct {
		Text              string  `json:"text" binding:"required,min=1"`
		ReferenceDatetime *string `json:"reference_datetime"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid assistant request payload."})
		return
	}

	ref := time.Now()
	if req.ReferenceDatetime != nil && *req.ReferenceDatetime != "" {
		if parsed, err := time.Parse(time.RFC3339, *req.ReferenceDatetime); err == nil {
			ref = parsed
		}
	}

	c.JSON(http.StatusOK, h.engine.Infer(req.Text, ref))
}

func (h *Handler) SaveFeedback(c *gin.Context) {
	userID := middleware.GetUserID(c)
	var req struct {
		OriginalText         string `json:"original_text" binding:"required"`
		CorrectedIntent      string `json:"corrected_intent" binding:"required"`
		CorrectedCategory    string `json:"corrected_category" binding:"required"`
		CorrectedAmountCents *int64 `json:"corrected_amount_cents"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid feedback payload."})
		return
	}

	id := fmt.Sprintf("fb_%d", time.Now().UnixNano())
	_, err := h.pool.Exec(c.Request.Context(), `
		INSERT INTO assistant_feedback (id, user_id, original_text, corrected_intent, corrected_category, corrected_amount_cents)
		VALUES ($1, $2, $3, $4, $5, $6)
	`, id, userID, req.OriginalText, req.CorrectedIntent, req.CorrectedCategory, req.CorrectedAmountCents)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to store assistant feedback."})
		return
	}

	c.JSON(http.StatusCreated, gin.H{"id": id})
}
