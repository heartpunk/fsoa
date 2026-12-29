# QEMU 11.1.2 source notices

## Translations and extracted models

**The derived material here is modified.** On 2026-11-13 the arithmetic
flag decoder was translated to Lean in Fsoa/Fild/GuestFlags.lean from
target/i386/tcg/cc_helper.c and cc_helper_template.h.inc. The x87 state
mapping in Fsoa/Fild/Mapping.lean follows target/i386/tcg/fpu_helper.c and
the field layout in include/fpu/softfloat-types.h. The three helper
files carry LGPL-2.1-or-later notices, reproduced below. See
[the full license](LICENSES/LGPL-2.1-or-later.txt).

The following Fsoa/Fild files materialize QEMU helper behavior as AYXG
models and supporting data. The source modules were recorded on
2026-11-13 and 2026-11-15 from an executable with SHA-256
`210c36c5e6474e3cff30a2df2da3cef8ad7fd7c4112e597ba8b33ed7fdd92842`.

- Source000000000039cae0.lean
- Source00000000003a6340.lean
- Source00000000003a8ee0.lean
- Source00000000003afd30.lean
- Source00000000003c0600.lean
- Source00000000003c0690.lean
- Source0000000000838810.lean
- Source00000000008388c0.lean

[Source.lean](Fsoa/Fild/Source.lean) assembles these models. The executable
digest above is the expected input recorded in the extractor. The original
binary and extraction JSON are absent from this snapshot.

## Compiled FILD tables

**These tables are derived from QEMU's modified SoftFloat implementation,
which in turn derives from John R. Hauser's SoftFloat Release 2a.** The Lean
fixture represents the compiled table data as address and byte pairs.

The [reference extractor](Fsoa/Fild/tools/extract_reference.py#L34-L41)
reads eight four-byte entries from each table. Its [two helper names](Fsoa/Fild/tools/extract_reference.py#L52)
and the corresponding model constants identify the following ranges. Each
SHA-256 covers only the 32 byte values in ascending fixture address order.

| Model and helper | Inclusive fixture addresses | SHA-256 |
| --- | --- | --- |
| [`parts64_uncanon_normal`](Fsoa/Fild/Source00000000003a6340.lean#L442) | `0xfada54–0xfada73` | `66497d4a9390010445e80df5db74c178793ffb257a9abb077db90ff7990ab581` |
| [`parts128_uncanon_normal.constprop.0`](Fsoa/Fild/Source00000000003a8ee0.lean#L301) | `0xfadacc–0xfadaeb` | `1737b5af1ef8e83920bd438a17ebf622f922d0c96902e2a8752ddc4858385a00` |

[`initialMemory`](Fsoa/Fild/Binding.lean#L171-L234) and
[`staticBytes`](Fsoa/Fild/GuestPreparation.lean#L13-L282) agree on all 269
fixed address and byte pairs. The tables account for 64 bytes. The remaining
205 comprise three NUL-terminated function names (77 bytes), a separate
120-byte data block and an eight-byte return slot.
[`cpuImage_static`](Fsoa/Fild/GuestRepresentative/Static.lean#L24-L36)
states how the representative preserves the fixture. These checks establish
internal agreement. They do not reproduce the original binary extraction.

The [120-byte block](Fsoa/Fild/Source00000000003afd30.lean#L428) at
`0xfae800–0xfae877` matches three little-endian, 40-byte
[`FloatFmt` records](https://github.com/qemu/qemu/blob/4fc49f46dc95d4a27de2509e7fceb2931e91faeb/include/fpu/softfloat-parts.h#L47-L58)
for [`floatx80_params`](https://github.com/qemu/qemu/blob/4fc49f46dc95d4a27de2509e7fceb2931e91faeb/fpu/softfloat.c#L520-L533).
Its fraction sizes are 63, 52 and 23 in QEMU's
[precision order](https://github.com/qemu/qemu/blob/4fc49f46dc95d4a27de2509e7fceb2931e91faeb/include/fpu/softfloat-types.h#L189-L193).
This is a comparison of values and layout. The extractor above identifies
only the two dispatch tables.

### Upstream source and terms

[QEMU v11.1.2](https://github.com/qemu/qemu/tree/4fc49f46dc95d4a27de2509e7fceb2931e91faeb)
defines [`partsN(uncanon_normal)`](https://github.com/qemu/qemu/blob/4fc49f46dc95d4a27de2509e7fceb2931e91faeb/fpu/softfloat-parts.c.inc#L294-L308)
and [instantiates it for 128 and 64 bits](https://github.com/qemu/qemu/blob/4fc49f46dc95d4a27de2509e7fceb2931e91faeb/fpu/softfloat.c#L1286-L1308).
The [x86 FILD helpers](https://github.com/qemu/qemu/blob/4fc49f46dc95d4a27de2509e7fceb2931e91faeb/target/i386/tcg/fpu_helper.c#L313-L336)
call [integer conversions](https://github.com/qemu/qemu/blob/4fc49f46dc95d4a27de2509e7fceb2931e91faeb/fpu/softfloat.c#L3849-L3860)
that use [`floatx80_round_pack_canonical`](https://github.com/qemu/qemu/blob/4fc49f46dc95d4a27de2509e7fceb2931e91faeb/fpu/softfloat.c#L1538-L1559).
That function selects between the two helpers. The source establishes the
connection to SoftFloat. It does not identify the license of an individual
compiler-generated table entry.

[QEMU's licensing note](https://github.com/qemu/qemu/blob/4fc49f46dc95d4a27de2509e7fceb2931e91faeb/LICENSE#L6-L15)
distinguishes GPL version 2 for the emulator as a whole from its file-specific
terms. FSOA's GPL-3.0-or-later grant covers original project work. The
upstream notices below remain in force for the respective derived material.

- The three x86 helper files cited above specify
  [LGPL-2.1-or-later](LICENSES/LGPL-2.1-or-later.txt).
- QEMU's SoftFloat headers identify portions under John R. Hauser's
  SoftFloat Release 2a terms, Fabrice Bellard's three-clause BSD terms and
  [GPL-2.0-or-later](LICENSES/GPL-2.0-or-later.txt). Each applies to the
  portions so identified. The notices in `softfloat.c`, `softfloat-parts.c.inc`
  and `softfloat-parts.h` specify SoftFloat-2a for contributions after
  December 1, 2014 unless otherwise indicated.

The source notices below include the original attribution, redistribution
conditions and warranty disclaimers.

## target/i386/tcg/cc_helper.c

```text
/*
 *  x86 condition code helpers
 *
 *  Copyright (c) 2003 Fabrice Bellard
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, see <http://www.gnu.org/licenses/>.
 */
```

## target/i386/tcg/cc_helper_template.h.inc

```text
/*
 *  x86 condition code helpers for AF/CF/OF
 *
 *  Copyright (c) 2008 Fabrice Bellard
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, see <http://www.gnu.org/licenses/>.
 */
```

## target/i386/tcg/fpu_helper.c

```text
/*
 *  x86 FPU, MMX/3DNow!/SSE/SSE2/SSE3/SSSE3/SSE4/PNI helpers
 *
 *  Copyright (c) 2003 Fabrice Bellard
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, see <http://www.gnu.org/licenses/>.
 */
```

## fpu/softfloat.c

```text
/*
 * QEMU float support
 *
 * The code in this source file is derived from release 2a of the SoftFloat
 * IEC/IEEE Floating-point Arithmetic Package. Those parts of the code (and
 * some later contributions) are provided under that license, as detailed below.
 * It has subsequently been modified by contributors to the QEMU Project,
 * so some portions are provided under:
 *  the SoftFloat-2a license
 *  the BSD license
 *  GPL-v2-or-later
 *
 * Any future contributions to this file after December 1st 2014 will be
 * taken to be licensed under the Softfloat-2a license unless specifically
 * indicated otherwise.
 */

/*
===============================================================================
This C source file is part of the SoftFloat IEC/IEEE Floating-point
Arithmetic Package, Release 2a.

Written by John R. Hauser.  This work was made possible in part by the
International Computer Science Institute, located at Suite 600, 1947 Center
Street, Berkeley, California 94704.  Funding was partially provided by the
National Science Foundation under grant MIP-9311980.  The original version
of this code was written as part of a project to build a fixed-point vector
processor in collaboration with the University of California at Berkeley,
overseen by Profs. Nelson Morgan and John Wawrzynek.  More information
is available through the Web page `http://HTTP.CS.Berkeley.EDU/~jhauser/
arithmetic/SoftFloat.html'.

THIS SOFTWARE IS DISTRIBUTED AS IS, FOR FREE.  Although reasonable effort
has been made to avoid it, THIS SOFTWARE MAY CONTAIN FAULTS THAT WILL AT
TIMES RESULT IN INCORRECT BEHAVIOR.  USE OF THIS SOFTWARE IS RESTRICTED TO
PERSONS AND ORGANIZATIONS WHO CAN AND WILL TAKE FULL RESPONSIBILITY FOR ANY
AND ALL LOSSES, COSTS, OR OTHER PROBLEMS ARISING FROM ITS USE.

Derivative works are acceptable, even for commercial purposes, so long as
(1) they include prominent notice that the work is derivative, and (2) they
include prominent notice akin to these four paragraphs for those parts of
this code that are retained.

===============================================================================
*/

/* BSD licensing:
 * Copyright (c) 2006, Fabrice Bellard
 * All rights reserved.
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions are met:
 *
 * 1. Redistributions of source code must retain the above copyright notice,
 * this list of conditions and the following disclaimer.
 *
 * 2. Redistributions in binary form must reproduce the above copyright notice,
 * this list of conditions and the following disclaimer in the documentation
 * and/or other materials provided with the distribution.
 *
 * 3. Neither the name of the copyright holder nor the names of its contributors
 * may be used to endorse or promote products derived from this software without
 * specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
 * AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
 * IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
 * ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
 * LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
 * CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
 * SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
 * INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
 * CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
 * ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF
 * THE POSSIBILITY OF SUCH DAMAGE.
 */

/* Portions of this work are licensed under the terms of the GNU GPL,
 * version 2 or later. See the COPYING file in the top-level directory.
 */
```

## fpu/softfloat-parts.c.inc

```text
/*
 * QEMU float support
 *
 * The code in this source file is derived from release 2a of the SoftFloat
 * IEC/IEEE Floating-point Arithmetic Package. Those parts of the code (and
 * some later contributions) are provided under that license, as detailed below.
 * It has subsequently been modified by contributors to the QEMU Project,
 * so some portions are provided under:
 *  the SoftFloat-2a license
 *  the BSD license
 *  GPL-v2-or-later
 *
 * Any future contributions to this file after December 1st 2014 will be
 * taken to be licensed under the Softfloat-2a license unless specifically
 * indicated otherwise.
 */
```

## include/fpu/softfloat-types.h

```text
/*
 * QEMU float support
 *
 * The code in this source file is derived from release 2a of the SoftFloat
 * IEC/IEEE Floating-point Arithmetic Package. Those parts of the code (and
 * some later contributions) are provided under that license, as detailed below.
 * It has subsequently been modified by contributors to the QEMU Project,
 * so some portions are provided under:
 *  the SoftFloat-2a license
 *  the BSD license
 *  GPL-v2-or-later
 *
 * This header holds definitions for code that might be dealing with
 * softfloat types but not need access to the actual library functions.
 */
/*
===============================================================================
This C header file is part of the SoftFloat IEC/IEEE Floating-point
Arithmetic Package, Release 2a.

Written by John R. Hauser.  This work was made possible in part by the
International Computer Science Institute, located at Suite 600, 1947 Center
Street, Berkeley, California 94704.  Funding was partially provided by the
National Science Foundation under grant MIP-9311980.  The original version
of this code was written as part of a project to build a fixed-point vector
processor in collaboration with the University of California at Berkeley,
overseen by Profs. Nelson Morgan and John Wawrzynek.  More information
is available through the Web page `http://HTTP.CS.Berkeley.EDU/~jhauser/
arithmetic/SoftFloat.html'.

THIS SOFTWARE IS DISTRIBUTED AS IS, FOR FREE.  Although reasonable effort
has been made to avoid it, THIS SOFTWARE MAY CONTAIN FAULTS THAT WILL AT
TIMES RESULT IN INCORRECT BEHAVIOR.  USE OF THIS SOFTWARE IS RESTRICTED TO
PERSONS AND ORGANIZATIONS WHO CAN AND WILL TAKE FULL RESPONSIBILITY FOR ANY
AND ALL LOSSES, COSTS, OR OTHER PROBLEMS ARISING FROM ITS USE.

Derivative works are acceptable, even for commercial purposes, so long as
(1) they include prominent notice that the work is derivative, and (2) they
include prominent notice akin to these four paragraphs for those parts of
this code that are retained.

===============================================================================
*/

/* BSD licensing:
 * Copyright (c) 2006, Fabrice Bellard
 * All rights reserved.
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions are met:
 *
 * 1. Redistributions of source code must retain the above copyright notice,
 * this list of conditions and the following disclaimer.
 *
 * 2. Redistributions in binary form must reproduce the above copyright notice,
 * this list of conditions and the following disclaimer in the documentation
 * and/or other materials provided with the distribution.
 *
 * 3. Neither the name of the copyright holder nor the names of its contributors
 * may be used to endorse or promote products derived from this software without
 * specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
 * AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
 * IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
 * ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
 * LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
 * CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
 * SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
 * INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
 * CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
 * ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF
 * THE POSSIBILITY OF SUCH DAMAGE.
 */

/* Portions of this work are licensed under the terms of the GNU GPL,
 * version 2 or later. See the COPYING file in the top-level directory.
 */
```

## include/fpu/softfloat-parts.h

```text
/*
 * Floating point intermediate representation
 *
 * The code in this source file is derived from release 2a of the SoftFloat
 * IEC/IEEE Floating-point Arithmetic Package. Those parts of the code (and
 * some later contributions) are provided under that license, as detailed below.
 * It has subsequently been modified by contributors to the QEMU Project,
 * so some portions are provided under:
 *  the SoftFloat-2a license
 *  the BSD license
 *  GPL-v2-or-later
 *
 * Any future contributions to this file after December 1st 2014 will be
 * taken to be licensed under the Softfloat-2a license unless specifically
 * indicated otherwise.
 */
```
