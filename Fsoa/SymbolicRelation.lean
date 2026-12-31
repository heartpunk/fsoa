module

public import Fsoa.EnvProduct
public import Oqqo.Pullback
public import Ayxg.QfAbv.SymbolicView

@[expose] public section

namespace Fsoa

abbrev SymbolicRelation := Oqqo.Constraints
export Ayxg.QfAbv (SymbolicView)
namespace SymbolicView
export Ayxg.QfAbv.SymbolicView (nil cons append eval_append take drop eval_take eval_drop env_ext eval_vars lookup_right eval_right bind eval_bind product eval_product)
end SymbolicView
namespace StateSpaces
export Oqqo.StateSpaces (pullback)
end StateSpaces
namespace StateMapping
export Oqqo.StateMapping (pullback pullback_relates)
end StateMapping
namespace SourceQuotient
export Oqqo.SourceQuotient (pullback pullback_relates)
end SourceQuotient
namespace LosslessStateMapping
export Oqqo.LosslessStateMapping (pullback)
end LosslessStateMapping

end Fsoa
