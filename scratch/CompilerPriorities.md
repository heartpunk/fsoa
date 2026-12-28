# Compiler priorities

1. Review the existing non-branching, representable value-transformation path end to end: inputs, implementation, construction discipline, both correctness directions, integration into `compile`, and actual validation. Identify what works and what remains without assuming a new implementation is needed.
2. Open the failed guard-construction case and bring in the abstract symbolic binding for analysis of the actual composed branch guard. A failed construction attempt is not itself a rejection.
3. Implement a justified disconnected-branch rejection using bit-level read/write dependence across the relevant composed relationships and the abstract binding; connect its evidence to the existing `Rejection.impossible` obligation. Distinguish proven impossibility from an inconclusive analysis.
