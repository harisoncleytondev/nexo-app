package agenda

import (
	"encoding/json"
	"fmt"
	"net/http"
	"time"

	"nexo-backend/internal/middleware"

	"github.com/gin-gonic/gin"
	"github.com/jackc/pgx/v5/pgxpool"
)

type CustomScheduleSlot struct {
	Date string `json:"date"`
	Time string `json:"time"`
}

type Handler struct {
	pool *pgxpool.Pool
}

func NewHandler(pool *pgxpool.Pool) *Handler {
	return &Handler{pool: pool}
}

func (h *Handler) ListEvents(c *gin.Context) {
	userID := middleware.GetUserID(c)
	rows, err := h.pool.Query(c.Request.Context(), `
		SELECT id, title, event_date, event_time, description, recurrence, custom_schedule
		FROM agenda_events WHERE user_id = $1 ORDER BY event_date ASC
	`, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to list agenda events."})
		return
	}
	defer rows.Close()

	list := []gin.H{}
	for rows.Next() {
		var id, title, desc, recurrence string
		var evDate time.Time
		var evTime *string
		var rawSchedule []byte
		if err := rows.Scan(&id, &title, &evDate, &evTime, &desc, &recurrence, &rawSchedule); err == nil {
			var slots []CustomScheduleSlot
			_ = json.Unmarshal(rawSchedule, &slots)
			if slots == nil {
				slots = []CustomScheduleSlot{}
			}
			list = append(list, gin.H{
				"id":              id,
				"title":           title,
				"date":            evDate.Format("2006-01-02"),
				"time":            evTime,
				"description":     desc,
				"recurrence":      recurrence,
				"custom_schedule": slots,
			})
		}
	}
	c.JSON(http.StatusOK, list)
}

func (h *Handler) CreateEvent(c *gin.Context) {
	userID := middleware.GetUserID(c)
	var req struct {
		Title          string               `json:"title" binding:"required"`
		Date           string               `json:"date" binding:"required"`
		Time           *string              `json:"time"`
		Description    string               `json:"description"`
		Recurrence     string               `json:"recurrence"`
		CustomSchedule []CustomScheduleSlot `json:"custom_schedule"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid event payload."})
		return
	}
	evDate, err := time.Parse("2006-01-02", req.Date)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid date format."})
		return
	}
	if req.Recurrence == "" {
		req.Recurrence = "Nenhuma"
	}
	if req.CustomSchedule == nil {
		req.CustomSchedule = []CustomScheduleSlot{}
	}
	schedJSON, _ := json.Marshal(req.CustomSchedule)

	id := fmt.Sprintf("ev_%d", time.Now().UnixNano())
	_, err = h.pool.Exec(c.Request.Context(), `
		INSERT INTO agenda_events (id, user_id, title, event_date, event_time, description, recurrence, custom_schedule)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
	`, id, userID, req.Title, evDate, req.Time, req.Description, req.Recurrence, schedJSON)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create event."})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"id":              id,
		"title":           req.Title,
		"date":            evDate.Format("2006-01-02"),
		"time":            req.Time,
		"description":     req.Description,
		"recurrence":      req.Recurrence,
		"custom_schedule": req.CustomSchedule,
	})
}

func (h *Handler) UpdateEvent(c *gin.Context) {
	userID := middleware.GetUserID(c)
	evID := c.Param("id")
	var req struct {
		Title          string               `json:"title" binding:"required"`
		Date           string               `json:"date" binding:"required"`
		Time           *string              `json:"time"`
		Description    string               `json:"description"`
		Recurrence     string               `json:"recurrence"`
		CustomSchedule []CustomScheduleSlot `json:"custom_schedule"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid event payload."})
		return
	}
	evDate, err := time.Parse("2006-01-02", req.Date)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid date format."})
		return
	}
	if req.CustomSchedule == nil {
		req.CustomSchedule = []CustomScheduleSlot{}
	}
	schedJSON, _ := json.Marshal(req.CustomSchedule)

	cmd, err := h.pool.Exec(c.Request.Context(), `
		UPDATE agenda_events
		SET title = $1, event_date = $2, event_time = $3, description = $4, recurrence = $5, custom_schedule = $6
		WHERE id = $7 AND user_id = $8
	`, req.Title, evDate, req.Time, req.Description, req.Recurrence, schedJSON, evID, userID)
	if err != nil || cmd.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Event not found."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "updated"})
}

func (h *Handler) DeleteEvent(c *gin.Context) {
	userID := middleware.GetUserID(c)
	evID := c.Param("id")
	cmd, err := h.pool.Exec(c.Request.Context(), `
		DELETE FROM agenda_events WHERE id = $1 AND user_id = $2
	`, evID, userID)
	if err != nil || cmd.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Event not found."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "deleted"})
}

func (h *Handler) ListTasks(c *gin.Context) {
	userID := middleware.GetUserID(c)
	rows, err := h.pool.Query(c.Request.Context(), `
		SELECT id, title, description, priority, due_date, notify_time, is_done, custom_schedule
		FROM todo_tasks WHERE user_id = $1
	`, userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to list tasks."})
		return
	}
	defer rows.Close()

	list := []gin.H{}
	for rows.Next() {
		var id, title, desc, priority string
		var dueDate *time.Time
		var notifyTime *string
		var isDone bool
		var rawSchedule []byte
		if err := rows.Scan(&id, &title, &desc, &priority, &dueDate, &notifyTime, &isDone, &rawSchedule); err == nil {
			var dueStr *string
			if dueDate != nil {
				s := dueDate.Format("2006-01-02")
				dueStr = &s
			}
			var slots []CustomScheduleSlot
			_ = json.Unmarshal(rawSchedule, &slots)
			if slots == nil {
				slots = []CustomScheduleSlot{}
			}
			list = append(list, gin.H{
				"id":              id,
				"title":           title,
				"description":     desc,
				"priority":        priority,
				"due_date":        dueStr,
				"notify_time":     notifyTime,
				"is_done":         isDone,
				"custom_schedule": slots,
			})
		}
	}
	c.JSON(http.StatusOK, list)
}

func (h *Handler) CreateTask(c *gin.Context) {
	userID := middleware.GetUserID(c)
	var req struct {
		Title          string               `json:"title" binding:"required"`
		Description    string               `json:"description"`
		Priority       string               `json:"priority"`
		DueDate        *string              `json:"due_date"`
		NotifyTime     *string              `json:"notify_time"`
		CustomSchedule []CustomScheduleSlot `json:"custom_schedule"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid task payload."})
		return
	}
	if req.Priority == "" {
		req.Priority = "Média"
	}
	if req.CustomSchedule == nil {
		req.CustomSchedule = []CustomScheduleSlot{}
	}
	schedJSON, _ := json.Marshal(req.CustomSchedule)

	var parsedDue *time.Time
	if req.DueDate != nil && *req.DueDate != "" {
		if d, err := time.Parse("2006-01-02", *req.DueDate); err == nil {
			parsedDue = &d
		}
	}

	id := fmt.Sprintf("tk_%d", time.Now().UnixNano())
	_, err := h.pool.Exec(c.Request.Context(), `
		INSERT INTO todo_tasks (id, user_id, title, description, priority, due_date, notify_time, is_done, custom_schedule)
		VALUES ($1, $2, $3, $4, $5, $6, $7, FALSE, $8)
	`, id, userID, req.Title, req.Description, req.Priority, parsedDue, req.NotifyTime, schedJSON)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create task."})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"id":              id,
		"title":           req.Title,
		"description":     req.Description,
		"priority":        req.Priority,
		"due_date":        req.DueDate,
		"notify_time":     req.NotifyTime,
		"is_done":         false,
		"custom_schedule": req.CustomSchedule,
	})
}

func (h *Handler) UpdateTask(c *gin.Context) {
	userID := middleware.GetUserID(c)
	taskID := c.Param("id")
	var req struct {
		Title          string               `json:"title" binding:"required"`
		Description    string               `json:"description"`
		Priority       string               `json:"priority"`
		DueDate        *string              `json:"due_date"`
		NotifyTime     *string              `json:"notify_time"`
		IsDone         bool                 `json:"is_done"`
		CustomSchedule []CustomScheduleSlot `json:"custom_schedule"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid task payload."})
		return
	}
	if req.CustomSchedule == nil {
		req.CustomSchedule = []CustomScheduleSlot{}
	}
	schedJSON, _ := json.Marshal(req.CustomSchedule)

	var parsedDue *time.Time
	if req.DueDate != nil && *req.DueDate != "" {
		if d, err := time.Parse("2006-01-02", *req.DueDate); err == nil {
			parsedDue = &d
		}
	}

	cmd, err := h.pool.Exec(c.Request.Context(), `
		UPDATE todo_tasks
		SET title = $1, description = $2, priority = $3, due_date = $4, notify_time = $5, is_done = $6, custom_schedule = $7
		WHERE id = $8 AND user_id = $9
	`, req.Title, req.Description, req.Priority, parsedDue, req.NotifyTime, req.IsDone, schedJSON, taskID, userID)
	if err != nil || cmd.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Task not found."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "updated"})
}

func (h *Handler) ToggleTask(c *gin.Context) {
	userID := middleware.GetUserID(c)
	taskID := c.Param("id")
	var req struct {
		IsDone bool `json:"is_done"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid toggle payload."})
		return
	}
	cmd, err := h.pool.Exec(c.Request.Context(), `
		UPDATE todo_tasks SET is_done = $1 WHERE id = $2 AND user_id = $3
	`, req.IsDone, taskID, userID)
	if err != nil || cmd.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Task not found."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"is_done": req.IsDone})
}

func (h *Handler) DeleteTask(c *gin.Context) {
	userID := middleware.GetUserID(c)
	taskID := c.Param("id")
	cmd, err := h.pool.Exec(c.Request.Context(), `
		DELETE FROM todo_tasks WHERE id = $1 AND user_id = $2
	`, taskID, userID)
	if err != nil || cmd.RowsAffected() == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Task not found."})
		return
	}
	c.JSON(http.StatusOK, gin.H{"status": "deleted"})
}
