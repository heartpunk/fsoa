module

public import Fsoa.SymbolicRelation
public import Fsoa.Compiler.ExpressionEquality
public import Ayxg.QfAbv.SymbolicLabel

@[expose] public section

namespace Fsoa.Compiler.Construction
open Ayxg.QfAbv
variable [FPInterpretation]

/-- A destination expression and its meaning under the fixed correspondence. -/
structure CheckedExpr (R : Env S → Env T → Prop) (input : Expr S sort) where
  val : Expr T sort
  property : ∀ s t, R s t → Eval.eval t val = Eval.eval s input

/-- A checked simplification of an access after its children are constructed. -/
structure AccessRewrite (R : Env S → Env T → Prop)
    (memory : Expr T (.array iw vw)) (address : Expr T (.bv iw)) where
  val : Expr T (.bv vw)
  property : ∀ s t, R s t → Eval.eval t val = Eval.eval t (.select iw vw memory address)

/-- Only source variables can request destination input expressions. There is
no expression-keyed lookup and no symbolic correspondence in this interface. -/
structure InputReads (R : Env S → Env T → Prop) where
  read : {sort : TermSort} → (v : Var S sort) → Option (CheckedExpr R (.var v))
  readAccess : {iw vw : Nat} → (memory : Expr S (.array iw vw)) → (address : Expr S (.bv iw)) →
    Option (CheckedExpr R (.select iw vw memory address)) := fun _ _ => none
  postAccess : {iw vw : Nat} → (memory : Expr T (.array iw vw)) → (address : Expr T (.bv iw)) →
    Option (AccessRewrite R memory address) := fun _ _ => none

def extendRelation (d : Decl) (R : Env S → Env T → Prop) :
    Env (d :: S) → Env (d :: T) → Prop
  | .cons a s, .cons b t => a = b ∧ R s t

def liftReads (d : Decl) {R : Env S → Env T → Prop} (reads : InputReads R) :
    InputReads (extendRelation d R) where
  read v := match v with
    | .here => some ⟨.var .here, by
        intro s t h
        cases s with | cons a s =>
          cases t with | cons b t => exact h.1.symm⟩
    | .there v => do
        let result ← reads.read v
        return ⟨Expr.weaken d result.val, by
          intro s t h
          cases s with | cons a s =>
            cases t with | cons b t =>
              change Eval.eval (.cons b t) (Expr.weaken d result.val) = Eval.eval s (.var v)
              exact (Expr.eval_rename (fun x => .there x) t (.cons b t)
                (fun _ => rfl) result.val).trans (result.property s t h.2)⟩

/-- Parallel let declarations extend the local context, not machine state. -/
def bindingTarget (T : Ctx) : Bindings S S' → Ctx
  | .nil => T
  | .cons name sort _ rest => ⟨name, sort⟩ :: bindingTarget T rest

def bindingRelation (R : Env S → Env T → Prop) :
    (bs : Bindings S S') → Env S' → Env (bindingTarget T bs) → Prop
  | .nil => R
  | .cons name sort _ rest => extendRelation ⟨name, sort⟩ (bindingRelation R rest)

def bindingReads {R : Env S → Env T → Prop} (reads : InputReads R) :
    (bs : Bindings S S') → InputReads (bindingRelation R bs)
  | .nil => reads
  | .cons name sort _ rest => liftReads ⟨name, sort⟩ (bindingReads reads rest)

structure CheckedBindings (R : Env S → Env T → Prop) (input : Bindings S S') where
  bindings : Bindings T (bindingTarget T input)
  correct : ∀ s t, R s t →
    bindingRelation R input (Eval.evalBindings s input) (Eval.evalBindings t bindings)

inductive MissingInput : Ctx → Type where
  | variable {S sort} (input : Var S sort) : MissingInput S
  | memoryRead {S iw vw} (memory : Expr S (.array iw vw)) (address : Expr S (.bv iw)) : MissingInput S
  | letBody {S S'} (bindings : Bindings S S') (missing : MissingInput S') : MissingInput S

/-- Facts supplied by the enclosing expression, not additional program inputs. -/
def ScopedRel (R : Env S → Env T → Prop) (facts : Expr S .bool) : Env S → Env T → Prop :=
  fun s t => R s t ∧ Eval.evalBool s facts = true

structure ReadRules (R : Env S → Env T → Prop) where
  State : Expr S .bool → Type
  init : (facts : Expr S .bool) → State facts
  push : {facts : Expr S .bool} → State facts → (fact : Expr S .bool) → State (.boolAnd facts fact)
  reads : {facts : Expr S .bool} → State facts → InputReads (ScopedRel R facts)

/-- Existing reads remain usable when a branch adds a local fact. -/
def unscopedRules {R : Env S → Env T → Prop} (reads : InputReads R) : ReadRules R where
  State := fun _ => Unit
  init := fun _ => ()
  push := fun _ _ => ()
  reads := fun {_} _ => {
    read := fun v => (reads.read v).map fun checked =>
      ⟨checked.val, fun s t h => checked.property s t h.1⟩
    readAccess := fun memory address => (reads.readAccess memory address).map fun checked =>
      ⟨checked.val, fun s t h => checked.property s t h.1⟩
    postAccess := fun memory address => (reads.postAccess memory address).map fun checked =>
      ⟨checked.val, fun s t h => checked.property s t h.1⟩ }

mutual

/-- Fixed structural construction. Semantic evidence cannot introduce syntax:
only input reads, recursive results, and the corresponding AST constructor do. -/
def constructExprScopedCore {R : Env S → Env T → Prop} (rules : ReadRules R)
    (facts : Expr S .bool) (state : rules.State facts) (e : Expr S sort) :
    Except (MissingInput S) (CheckedExpr (ScopedRel R facts) e) :=
  match e with
  | .var v => match (rules.reads state).read v with
    | some result => .ok result
    | none => .error (.variable v)
  | .boolLit b => .ok ⟨.boolLit b, fun _ _ _ => rfl⟩
  | .bvLit w n => .ok ⟨.bvLit w n, fun _ _ _ => rfl⟩
  | .rmLit rm => .ok ⟨.rmLit rm, fun _ _ _ => rfl⟩
  | .boolNot a => do
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.boolNot a'.val, by intro s t related; simp only [Eval.eval, a'.property s t related]⟩
  | .boolAnd a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules (.boolAnd facts a) (rules.push state a) b
    return ⟨.boolAnd a'.val b'.val, by
      intro s t related
      have left := a'.property s t related
      cases ha : Eval.eval s a with
      | false => simp [Eval.eval, left, ha]
      | true =>
        have branchFact : ScopedRel R (.boolAnd facts a) s t :=
          ⟨related.1, by simpa [Eval.evalBool, Eval.eval, ha] using related.2⟩
        simp [Eval.eval, left, ha, b'.property s t branchFact]⟩
  | .boolOr a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules (.boolAnd facts (.boolNot a)) (rules.push state (.boolNot a)) b
    return ⟨.boolOr a'.val b'.val, by
      intro s t related
      have left := a'.property s t related
      cases ha : Eval.eval s a with
      | true => simp [Eval.eval, left, ha]
      | false =>
        have branchFact : ScopedRel R (.boolAnd facts (.boolNot a)) s t :=
          ⟨related.1, by simpa [Eval.evalBool, Eval.eval, ha] using related.2⟩
        simp [Eval.eval, left, ha, b'.property s t branchFact]⟩
  | .bvBin op w a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    return ⟨.bvBin op w a'.val b'.val, by intro s t related; simp only [Eval.eval, a'.property s t related, b'.property s t related]⟩
  | .bvNot w a => do
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.bvNot w a'.val, by intro s t related; simp only [Eval.eval, a'.property s t related]⟩
  | .eqBv w a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    return ⟨.eqBv w a'.val b'.val, by intro s t related; simp only [Eval.eval, a'.property s t related, b'.property s t related]⟩
  | .bvUlt w a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    return ⟨.bvUlt w a'.val b'.val, by intro s t related; simp only [Eval.eval, a'.property s t related, b'.property s t related]⟩
  | .ite c a b => do
    let c' ← constructExprScopedCore rules facts state c
    let a' ← constructExprScopedCore rules (.boolAnd facts c) (rules.push state c) a
    let b' ← constructExprScopedCore rules (.boolAnd facts (.boolNot c)) (rules.push state (.boolNot c)) b
    return ⟨.ite c'.val a'.val b'.val, by
      intro s t related
      have test := c'.property s t related
      cases hc : Eval.eval s c with
      | false =>
        have branchFact : ScopedRel R (.boolAnd facts (.boolNot c)) s t := by
          exact ⟨related.1, by simpa [Eval.evalBool, Eval.eval, hc] using related.2⟩
        simp [Eval.eval, test, hc, b'.property s t branchFact]
      | true =>
        have branchFact : ScopedRel R (.boolAnd facts c) s t := by
          exact ⟨related.1, by simpa [Eval.evalBool, Eval.eval, hc] using related.2⟩
        simp [Eval.eval, test, hc, a'.property s t branchFact]⟩
  | .fpFromBits f a => do
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.fpFromBits f a'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related]⟩
  | .fpToBits f a => do
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.fpToBits f a'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related]⟩
  | .fpUnary op f a => do
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.fpUnary op f a'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related]⟩
  | .fpBinary op f a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    return ⟨.fpBinary op f a'.val b'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related, b'.property s t related]⟩
  | .fpRounded op f rm a b => do
    let rm' ← constructExprScopedCore rules facts state rm
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    return ⟨.fpRounded op f rm'.val a'.val b'.val, by
      intro s t related; simp only [Eval.eval, rm'.property s t related, a'.property s t related, b'.property s t related]⟩
  | .fpFma f rm a b c => do
    let rm' ← constructExprScopedCore rules facts state rm
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    let c' ← constructExprScopedCore rules facts state c
    return ⟨.fpFma f rm'.val a'.val b'.val c'.val, by
      intro s t related; simp only [Eval.eval, rm'.property s t related, a'.property s t related, b'.property s t related, c'.property s t related]⟩
  | .fpSqrt f rm a => do
    let rm' ← constructExprScopedCore rules facts state rm
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.fpSqrt f rm'.val a'.val, by
      intro s t related; simp only [Eval.eval, rm'.property s t related, a'.property s t related]⟩
  | .fpRoundToIntegral f rm a => do
    let rm' ← constructExprScopedCore rules facts state rm
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.fpRoundToIntegral f rm'.val a'.val, by
      intro s t related; simp only [Eval.eval, rm'.property s t related, a'.property s t related]⟩
  | .fpCompare op f a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    return ⟨.fpCompare op f a'.val b'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related, b'.property s t related]⟩
  | .fpClassify op f a => do
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.fpClassify op f a'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related]⟩
  | .fpToBv signed f w rm a => do
    let rm' ← constructExprScopedCore rules facts state rm
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.fpToBv signed f w rm'.val a'.val, by
      intro s t related; simp only [Eval.eval, rm'.property s t related, a'.property s t related]⟩
  | .fpFromBv signed w f rm a => do
    let rm' ← constructExprScopedCore rules facts state rm
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.fpFromBv signed w f rm'.val a'.val, by
      intro s t related; simp only [Eval.eval, rm'.property s t related, a'.property s t related]⟩
  | .fpCast src dst rm a => do
    let rm' ← constructExprScopedCore rules facts state rm
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.fpCast src dst rm'.val a'.val, by
      intro s t related; simp only [Eval.eval, rm'.property s t related, a'.property s t related]⟩
  | .eqFp f a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    return ⟨.eqFp f a'.val b'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related, b'.property s t related]⟩
  | .eqRoundingMode a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    return ⟨.eqRoundingMode a'.val b'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related, b'.property s t related]⟩
  | .constArray iw vw a => do
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.constArray iw vw a'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related]⟩
  | .zeroExt w n a => do
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.zeroExt w n a'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related]⟩
  | .signExt w n a => do
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.signExt w n a'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related]⟩
  | .extract spec a => do
    let a' ← constructExprScopedCore rules facts state a
    return ⟨.extract spec a'.val, by
      intro s t related
      exact congrArg (BitVec.extractLsb spec.hi spec.lo) (a'.property s t related)⟩
  | .concat hi lo a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    return ⟨.concat hi lo a'.val b'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related, b'.property s t related]⟩
  | .select iw vw mem key => do
    match (rules.reads state).readAccess mem key with
    | some mapped => return mapped
    | none =>
      match constructExprScopedCore rules facts state mem with
      | .error _ => throw (.memoryRead mem key)
      | .ok mem' =>
        let key' ← constructExprScopedCore rules facts state key
        match (rules.reads state).postAccess mem'.val key'.val with
        | some simplified =>
          return ⟨simplified.val, by
            intro s t related
            have result := simplified.property s t related
            simpa only [Eval.eval, mem'.property s t related, key'.property s t related] using result⟩
        | none =>
          return ⟨.select iw vw mem'.val key'.val, by
            intro s t related; simp only [Eval.eval, mem'.property s t related, key'.property s t related]⟩
  | .store iw vw mem key value => do
    let mem' ← constructExprScopedCore rules facts state mem
    let key' ← constructExprScopedCore rules facts state key
    let value' ← constructExprScopedCore rules facts state value
    return ⟨.store iw vw mem'.val key'.val value'.val, by
      intro s t related; simp only [Eval.eval, mem'.property s t related, key'.property s t related, value'.property s t related]⟩
  | .bvUle w a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    return ⟨.bvUle w a'.val b'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related, b'.property s t related]⟩
  | .bvSlt w a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    return ⟨.bvSlt w a'.val b'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related, b'.property s t related]⟩
  | .bvSle w a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    return ⟨.bvSle w a'.val b'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related, b'.property s t related]⟩
  | .eqBool a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    return ⟨.eqBool a'.val b'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related, b'.property s t related]⟩
  | .eqArray iw vw a b => do
    let a' ← constructExprScopedCore rules facts state a
    let b' ← constructExprScopedCore rules facts state b
    return ⟨.eqArray iw vw a'.val b'.val, by
      intro s t related; simp only [Eval.eval, a'.property s t related, b'.property s t related]⟩
  | .letPar bindings body => do
    let translated ← constructBindingsScopedCore rules facts state bindings
    let bodyRules := unscopedRules (bindingReads (rules.reads state) bindings)
    let body' ← (constructExprScopedCore bodyRules (.boolLit true) (bodyRules.init (.boolLit true)) body).mapError (.letBody bindings)
    return ⟨.letPar translated.bindings body'.val, by
      intro s t related
      exact body'.property _ _ ⟨translated.correct s t related, rfl⟩⟩

/-- Every parallel RHS is translated in the original input context. -/
def constructBindingsScopedCore {R : Env S → Env T → Prop} (rules : ReadRules R)
    (facts : Expr S .bool) (state : rules.State facts) :
    (bs : Bindings S S') → Except (MissingInput S) (CheckedBindings (ScopedRel R facts) bs)
  | .nil => .ok ⟨.nil, fun _ _ h => h⟩
  | .cons name sort rhs rest => do
    let rhs' ← constructExprScopedCore rules facts state rhs
    let rest' ← constructBindingsScopedCore rules facts state rest
    return ⟨.cons name sort rhs'.val rest'.bindings, by
      intro s t related
      exact ⟨(rhs'.property s t related).symm, rest'.correct s t related⟩⟩

end

/-- Construct using a single initialized fact state, extended at branch points. -/
def constructExprScoped {R : Env S → Env T → Prop} (rules : ReadRules R)
    (facts : Expr S .bool) (e : Expr S sort) :
    Except (MissingInput S) (CheckedExpr (ScopedRel R facts) e) :=
  constructExprScopedCore rules facts (rules.init facts) e

def constructBindingsScoped {R : Env S → Env T → Prop} (rules : ReadRules R)
    (facts : Expr S .bool) (bs : Bindings S S') :
    Except (MissingInput S) (CheckedBindings (ScopedRel R facts) bs) :=
  constructBindingsScopedCore rules facts (rules.init facts) bs

omit [FPInterpretation] in
theorem bindingRelation_mono {R Q : Env S → Env T → Prop}
    (implies : ∀ s t, R s t → Q s t) :
    (bs : Bindings S S') → ∀ s t, bindingRelation R bs s t → bindingRelation Q bs s t
  | .nil => implies
  | .cons name sort rhs rest => by
    intro s t h
    cases s with | cons a s =>
      cases t with | cons b t =>
        exact ⟨h.1, bindingRelation_mono implies rest s t h.2⟩
termination_by bs => sizeOf bs

/-- The original API uses no branch-specific read rules. -/
def constructExpr {R : Env S → Env T → Prop} (reads : InputReads R) (e : Expr S sort) :
    Except (MissingInput S) (CheckedExpr R e) :=
  (constructExprScoped (unscopedRules reads) (.boolLit true) e).map fun checked =>
    ⟨checked.val, fun s t related => checked.property s t ⟨related, rfl⟩⟩

def constructBindings {R : Env S → Env T → Prop} (reads : InputReads R) (bs : Bindings S S') :
    Except (MissingInput S) (CheckedBindings R bs) :=
  (constructBindingsScoped (unscopedRules reads) (.boolLit true) bs).map fun checked =>
    ⟨checked.bindings, fun s t related => bindingRelation_mono (fun _ _ h => h.1) bs _ _ (checked.correct s t ⟨related, rfl⟩)⟩

/-- Acceptance requires this exact constructor and the same fixed input reads.
A semantic-equivalence proof alone cannot populate `built`. -/
structure Translated {R : Env S → Env T → Prop}
    (reads : InputReads R) (input : Expr S sort) where
  result : Expr T sort
  built : (constructExpr reads input).toOption.map (fun checked => checked.val) = some result

/-- Construction already carries the semantic proof; consumers need not repeat it. -/
theorem Translated.correct {R : Env S → Env T → Prop} {reads : InputReads R}
    {input : Expr S sort} (output : Translated reads input) :
    ∀ s t, R s t → Eval.eval t output.result = Eval.eval s input := by
  have built := output.built
  cases h : constructExpr reads input with
  | error issue => simp [h, Except.toOption] at built
  | ok checked =>
    have eq : checked.val = output.result := by simpa [h, Except.toOption] using built
    rw [← eq]
    exact checked.property

/-- Meaning of a supplied observation; it is not an expression lookup API. -/
def Observes (projection : Subst T S) (s : Env S) (t : Env T) : Prop :=
  Subst.eval projection s = t

/-- Default input binding recognizes only source VARIABLES in destination slots.
Compound observations are never treated as input bindings. -/
def findInput (v : Var S sort) : {T : Ctx} → (projection : Subst T S) →
    Option (CheckedExpr (Observes projection) (.var v))
  | [], _ => none
  | d :: rest, projection => by
    let tail := (findInput v (fun w : Var rest _ => projection (.there w))).map fun result =>
      (⟨Expr.weaken d result.val, by
        intro s t related
        cases t with | cons value t =>
          have rt : Observes (fun w : Var rest _ => projection (.there w)) s t := by
            exact (Env.cons.inj related).2
          exact (Expr.eval_rename (fun w => .there w) t (.cons value t)
            (fun _ => rfl) result.val).trans (result.property s t rt)⟩ :
        CheckedExpr (Observes projection) (.var v))
    by_cases same : d.sort = sort
    · subst sort
      exact match Fsoa.Compiler.matchExpr (projection (.here : Var (d :: rest) d.sort)) (.var v) with
      | none => tail
      | some matched => some ⟨.var .here, by
          intro s t related
          subst t
          change Env.lookup (Subst.eval projection s) .here = _
          rw [Subst.eval_lookup, eq_of_heq matched.down]⟩
    · exact tail

/-- Derive a target-context inverse through a chain of bitwise NOT,
XOR-literal, addition-literal, and subtraction-literal operations. Each recursive step proves its own reconstruction. -/
def invertBvInput {R : Env S → Env T → Prop} (v : Var S (.bv width))
    (source : Expr S (.bv width)) (target : Expr T (.bv width))
    (corresponds : ∀ s t, R s t → Eval.eval t target = Eval.eval s source) :
    Option (CheckedExpr R (.var v)) :=
  match source with
  | .var input =>
    if same : input = v then
      some ⟨target, by subst input; exact corresponds⟩
    else none
  | .bvNot _ inner =>
    invertBvInput v inner (.bvNot width target) (by
      intro s t related
      simp only [Eval.eval, corresponds s t related, BitVec.not_not])
  | .bvBin op _ inner rhs =>
    match op with
    | .add =>
      match rhs with
      | .bvLit _ offset =>
        invertBvInput v inner (.bvBin .sub width target (.bvLit width offset)) (by
          intro s t related
          simp only [Eval.eval, Eval.BvBinOp.apply, corresponds s t related,
            BitVec.add_sub_cancel])
      | _ => none
    | .sub =>
      match rhs with
      | .bvLit _ offset =>
        invertBvInput v inner (.bvBin .add width target (.bvLit width offset)) (by
          intro s t related
          simp only [Eval.eval, Eval.BvBinOp.apply, corresponds s t related,
            BitVec.sub_add_cancel])
      | _ => none
    | .xor =>
      match rhs with
      | .bvLit _ mask =>
        invertBvInput v inner (.bvBin .xor width target (.bvLit width mask)) (by
          intro s t related
          simp only [Eval.eval, Eval.BvBinOp.apply, corresponds s t related,
            BitVec.xor_assoc, BitVec.xor_self, BitVec.xor_zero])
      | _ => none
    | _ => none
  | _ => none
termination_by sizeOf source

/-- Search the retained slots and invert a supported chain for a source input. -/
def findInvertedInput (v : Var S (.bv width)) : {T : Ctx} → (projection : Subst T S) →
    Option (CheckedExpr (Observes projection) (.var v))
  | [], _ => none
  | d :: rest, projection => by
    cases d with
    | mk name ds =>
      let tail := (findInvertedInput v (fun w : Var rest _ => projection (.there w))).map fun result =>
        (⟨Expr.weaken ⟨name, ds⟩ result.val, by
            intro s t related
            cases t with | cons value t =>
              have rt : Observes (fun w : Var rest _ => projection (.there w)) s t := by
                exact (Env.cons.inj related).2
              exact (Expr.eval_rename (fun x => .there x) t (.cons value t)
                (fun _ => rfl) result.val).trans (result.property s t rt)⟩ :
          CheckedExpr (Observes projection) (.var v))
      by_cases same : ds = .bv width
      · subst ds
        let source := projection (.here : Var (⟨name, .bv width⟩ :: rest) (.bv width))
        let candidate := invertBvInput (R := Observes projection) v source (.var .here) (by
          intro s t related
          subst t
          exact Subst.eval_lookup projection s .here)
        exact candidate.orElse (fun _ => tail)
      · exact tail

def directReads (projection : Subst T S) : InputReads (Observes projection) where
  read := fun {sort} v =>
    match findInput v projection with
    | some result => some result
    | none => match sort with
      | .bv _ => findInvertedInput v projection
      | _ => none

/-- The actual symbolic relation supplied by the compiler problem. -/
def Bound (binding : SymbolicRelation (S ++ T)) (s : Env S) (t : Env T) : Prop :=
  binding.Holds (pairEnv s t)

/-- Search an AYXG Boolean conjunction for an exact conjunct. The returned
proof makes the search result usable under the whole expression. -/
def findBoolConjunct (needle : Expr Γ .bool) (expression : Expr Γ .bool) :
    Option (PLift (∀ env, Eval.evalBool env expression = true → Eval.evalBool env needle = true)) :=
  match Fsoa.Compiler.matchExpr expression needle with
  | some same => some ⟨by intro env h; cases same.down; exact h⟩
  | none =>
    match expression with
    | .boolAnd left right =>
      match findBoolConjunct needle left with
      | some found => some ⟨by
          intro env h
          have both : Eval.evalBool env left = true ∧ Eval.evalBool env right = true := by
            simpa [Eval.evalBool, Eval.eval] using h
          exact found.down env both.1⟩
      | none => (findBoolConjunct needle right).map fun found => ⟨by
          intro env h
          have both : Eval.evalBool env left = true ∧ Eval.evalBool env right = true := by
            simpa [Eval.evalBool, Eval.eval] using h
          exact found.down env both.2⟩
    | _ => none
termination_by sizeOf expression

/-- Search the binding itself, including nested conjunctions. Quantified clauses
are preserved but not inspected by this initial direct-equality search. -/
def findBindingConjunct (needle : Expr Γ .bool) : (binding : SymbolicRelation Γ) →
    Option (PLift (∀ env, binding.Holds env → Eval.evalBool env needle = true))
  | .atom expression => (findBoolConjunct needle expression).map fun found =>
      ⟨fun env h => found.down env h⟩
  | .and left right =>
      match findBindingConjunct needle left with
      | some found => some ⟨fun env h => found.down env h.1⟩
      | none => (findBindingConjunct needle right).map fun found =>
          ⟨fun env h => found.down env h.2⟩
  | .forallBv _ _ _ => none

/-- The target variables of one bit-vector width. -/
def bvVariables (width : Nat) : (target : Ctx) → List (Var target (.bv width))
  | [] => []
  | d :: rest => by
    cases d with
    | mk name sort =>
      let tail : List (Var (⟨name, sort⟩ :: rest) (.bv width)) :=
        (bvVariables width rest).map Var.there
      by_cases same : sort = .bv width
      · subst sort
        exact .here :: tail
      · exact tail

/-- Derive a direct source read by finding its actual equality in the symbolic
binding. Every returned input expression lives in the target context. -/
def findDirectBindingInput (binding : SymbolicRelation (S ++ T)) (v : Var S (.bv width)) :
    Option (CheckedExpr (Bound binding) (.var v)) :=
  (bvVariables width T).findSome? fun target =>
    let equality : Expr (S ++ T) .bool :=
      .eqBv width (.var (leftVar v)) (.var (rightVar S target))
    match findBindingConjunct equality binding with
    | none => none
    | some evidence => some ⟨.var target, by
        intro s t related
        have h := evidence.down (pairEnv s t) related
        simp only [equality, Eval.evalBool, Eval.eval, pair_lookup_left,
          SymbolicView.lookup_right, beq_iff_eq] at h
        exact h.symm⟩


/-- Construct reads against the actual symbolic binding. The projection is a
computational view of that binding, justified by its exactness theorem. -/
def readsFromBinding (projection : Subst T S) (binding : SymbolicRelation (S ++ T))
    (exactBinding : ∀ s t, Bound binding s t ↔ Observes projection s t) :
    InputReads (Bound binding) := by
  let fromProjection : InputReads (Bound binding) := {
    read := fun v => (directReads projection).read v |>.map fun found =>
      ⟨found.val, fun s t related => found.property s t ((exactBinding s t).1 related)⟩ }
  refine { read := ?_ }
  intro sort v
  cases sort with
  | bv width => exact (findDirectBindingInput binding v).orElse (fun _ => fromProjection.read v)
  | bool => exact fromProjection.read v
  | array iw vw => exact fromProjection.read v
  | fp format => exact fromProjection.read v
  | roundingMode => exact fromProjection.read v

inductive OutputIssue (S O : Ctx) where
  | at {sort} (slot : Var O sort) (input : MissingInput S)

inductive LabelIssue (S T : Ctx) where
  | guard (input : MissingInput S)
  | output (issue : OutputIssue S T)

structure InputIssue (S T : Ctx) where
  edgeIndex : Nat
  issue : LabelIssue S T

structure CheckedUpdate (R : Env S → Env T → Prop) (rhs : Subst O S) where
  val : StateUpdate T O
  property : ∀ s t, R s t → val.eval t = Subst.eval rhs s

def constructUpdate {R : Env S → Env T → Prop} (reads : InputReads R) :
    {O : Ctx} → (rhs : Subst O S) → Except (OutputIssue S O) (CheckedUpdate R rhs)
  | [], _ => .ok ⟨.nil, fun _ _ _ => rfl⟩
  | _ :: _, rhs => do
    let head ← (constructExpr reads (rhs .here)).mapError (.at .here)
    let tail ← (constructUpdate reads (fun v => rhs (.there v))).mapError
      (fun issue => match issue with | .at slot input => .at (.there slot) input)
    return ⟨.cons head.val tail.val, by
      intro s t related
      change Env.cons _ _ = Env.cons _ _
      rw [head.property s t related, tail.property s t related]⟩

structure CheckedLabel (R : Env S → Env T → Prop)
    (guard : Expr S .bool) (rhs : Subst T S) where
  val : SymbolicLabel T
  property : ∀ s t, R s t →
    Eval.evalBool t val.guard = Eval.evalBool s guard ∧ val.update.eval t = Subst.eval rhs s

def constructLabel {R : Env S → Env T → Prop} (reads : InputReads R)
    (guard : Expr S .bool) (rhs : Subst T S) :
    Except (LabelIssue S T) (CheckedLabel R guard rhs) := do
  let g ← (constructExpr reads guard).mapError .guard
  let u ← (constructUpdate reads rhs).mapError .output
  return ⟨⟨g.val, u.val⟩, fun s t h => ⟨g.property s t h, u.property s t h⟩⟩

/-- Compose the source update into the retained observation before translating.
This preserves symbolic computation in terms of the original inputs. -/
def outputExpressions (projection : Subst T S) (label : SymbolicLabel S) : Subst T S :=
  fun v => Expr.subst label.update.toSubst (projection v)

abbrev LabelResult (R : Env S → Env T → Prop) (projection : Subst T S) (label : SymbolicLabel S) :=
  CheckedLabel R label.guard (outputExpressions projection label)

structure LabelSequence (R : Env S → Env T → Prop) (projection : Subst T S) (labels : List (SymbolicLabel S)) where
  pairs : List ((label : SymbolicLabel S) × LabelResult R projection label)
  inputs : pairs.map (fun pair => pair.1) = labels

def LabelSequence.outputs {R : Env S → Env T → Prop} {projection : Subst T S} {labels : List (SymbolicLabel S)}
    (sequence : LabelSequence R projection labels) : List (SymbolicLabel T) :=
  sequence.pairs.map (fun pair => pair.2.val)

def constructLabels {R : Env S → Env T → Prop} (projection : Subst T S) (reads : InputReads R) :
    (labels : List (SymbolicLabel S)) → Except (InputIssue S T) (LabelSequence R projection labels)
  | [] => .ok ⟨[], rfl⟩
  | label :: rest => do
    let head ← (constructLabel reads label.guard (outputExpressions projection label)).mapError
      (fun issue => ⟨0, issue⟩)
    let tail ← (constructLabels projection reads rest).mapError
      (fun issue => { issue with edgeIndex := issue.edgeIndex + 1 })
    return ⟨⟨label, head⟩ :: tail.pairs, by simp only [List.map_cons, tail.inputs]⟩

end Fsoa.Compiler.Construction
