# FILD whole-binary compiler probe

Pass a WRUH `wruh-fresh-bundle-v1` JSON file or an extracted census `functions/`
directory of individual `ghot-fresh-function-v1` JSON files to
`lake exe fsoa_fild_compiler <input>`.
The directory form reads one function model at a time, so a large binary's
function archive can be extracted before invocation without retaining every
typed model in memory. The adapter constructs one shared FILD `BinaryContext`
and invokes the compiler's current first wave once for each function.

The output reports translated edges, mapping requests, and unfinished work for
that first wave. It is an invocation probe, not a claim that full-region FSOA
specialization or minimization has completed. WRUH extraction remains an
external input step.
