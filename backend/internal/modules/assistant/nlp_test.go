package assistant

import (
	"testing"
	"time"
)

func TestPureGoInference(t *testing.T) {
	engine, err := NewEngine()
	if err != nil {
		t.Fatalf("failed to initialize NLP engine: %v", err)
	}

	ref := time.Date(2026, 12, 5, 14, 0, 0, 0, time.UTC)

	res1 := engine.Infer("Comprei uma coca 10 real no pix as 10 horas no dia 10", ref)
	if res1.Intent != "despesa" {
		t.Errorf("expected intent despesa, got %s", res1.Intent)
	}
	if res1.Data.SuggestedCategory != "Alimentação" {
		t.Errorf("expected category Alimentação, got %s", res1.Data.SuggestedCategory)
	}
	if res1.Data.Amount == nil || *res1.Data.Amount != 10.0 {
		t.Errorf("expected amount 10.0, got %v", res1.Data.Amount)
	}
	if res1.Data.Date != "2026-12-10" {
		t.Errorf("expected date 2026-12-10, got %s", res1.Data.Date)
	}
	if res1.Data.Time == nil || *res1.Data.Time != "10:00" {
		t.Errorf("expected time 10:00, got %v", res1.Data.Time)
	}

	res2 := engine.Infer("Lembrar de pagar a internet", ref)
	if res2.Intent != "tarefa" {
		t.Errorf("expected intent tarefa, got %s", res2.Intent)
	}
	if res2.Data.Time != nil {
		t.Errorf("expected nil time for task without explicit time, got %v", *res2.Data.Time)
	}

	res3 := engine.Infer("Dentista amanha as 14h30", ref)
	if res3.Intent != "agenda" {
		t.Errorf("expected intent agenda, got %s", res3.Intent)
	}
	if res3.Data.Date != "2026-12-06" {
		t.Errorf("expected date 2026-12-06, got %s", res3.Data.Date)
	}
	if res3.Data.Time == nil || *res3.Data.Time != "14:30" {
		t.Errorf("expected time 14:30, got %v", res3.Data.Time)
	}
}

func BenchmarkPureGoInference(b *testing.B) {
	engine, err := NewEngine()
	if err != nil {
		b.Fatalf("failed to initialize NLP engine: %v", err)
	}
	ref := time.Date(2026, 12, 5, 14, 0, 0, 0, time.UTC)
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		_ = engine.Infer("Comprei uma coca 10 real no pix as 10 horas no dia 10", ref)
	}
}
