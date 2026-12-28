import FildUtem

namespace Fsoa.Fild.Utem
open Ayxg.QfAbv Ayxg.LTS.QfAbv Futamura.Reference
set_option maxRecDepth 10000
variable [FPInterpretation]

/-- Bind only the fixture's existing immutable initial bytes. No guest-state
byte or arbitrary scratch value is chosen by this initializer. -/
def bindBytes : List (Nat × BitVec 8) → Expr Γ (.array 64 8) → Expr Γ (.array 64 8)
  | [], memory => memory
  | (address, value) :: rest, memory =>
      bindBytes rest (.store 64 8 memory (.bvLit 64 address) (.bvLit 8 value.toNat))

theorem bindBytes_eval (bytes : List (Nat × BitVec 8))
    (expression : Expr Γ (.array 64 8)) (env : Env Γ) (memory : Mem 64 8)
    (same : Eval.eval env expression = memory)
    (fixed : ∀ address value, (address, value) ∈ bytes →
      memory (BitVec.ofNat 64 address) = value) :
    Eval.eval env (bindBytes bytes expression) = memory := by
  induction bytes generalizing expression with
  | nil => exact same
  | cons head rest ih =>
    have headFixed : memory (BitVec.ofNat 64 head.1) = head.2 :=
      fixed head.1 head.2 (by simp)
    apply ih
    · apply Mem.ext
      intro address
      simp only [Eval.eval, same, Eval.memStore, Mem.read_ofFn]
      split <;> simp_all
    · intro address value member
      exact fixed address value (List.mem_cons_of_mem head member)

def prepareInput : StateUpdate Remaining Remaining :=
  .cons (.var .here)
    (.cons (bindBytes GuestPreparation.staticBytes (.var (.there .here))) .nil)

def preparedEntry : StateUpdate Remaining SourceData.Host := prepareInput.compose entry

theorem preparedEntry_exact (ram : GuestPreparation.RAM) (operand : Input)
    (memory : Mem 64 8) (prepared : GuestPreparation.Prepared ram memory) :
    preparedEntry.eval (.cons operand (.cons memory .nil)) =
      (sourceEntryWithMemory operand memory).env := by
  rw [preparedEntry, StateUpdate.eval_compose]
  have fixed := bindBytes_eval GuestPreparation.staticBytes
    (Expr.var (Γ := Remaining) (.there .here)) (.cons operand (.cons memory .nil))
    memory rfl prepared.1
  change entry.eval (.cons operand (.cons
    (Eval.eval (.cons operand (.cons memory .nil))
      (bindBytes GuestPreparation.staticBytes (Expr.var (Γ := Remaining) (.there .here)))) .nil)) = _
  rw [fixed]
  exact entry_exact operand memory

def trackedPrepared : Tracked SourceData.Host := tracked ++
  GuestPreparation.staticBytes.map fun byte => ⟨_, .memory (slot[90]) (BitVec.ofNat 64 byte.1)⟩

def preparedResidual (budget : Nat) :=
  Futamura.Reference.project budget trackedPrepared (fun (_ : Unit) => preparedEntry) () system

theorem preparedResidual_correct (budget : Nat) (ram : GuestPreparation.RAM) :
    ∃ R, Futamura.Sketch.ProjectionCorrect
      (specification budget (fun (_ : Unit) => preparedEntry)
        (observations ram))
      () system (preparedResidual budget) R :=
  project_correct budget trackedPrepared (fun (_ : Unit) => preparedEntry)
    (observations ram) () system

end Fsoa.Fild.Utem
