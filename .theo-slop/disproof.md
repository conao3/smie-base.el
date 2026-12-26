# Stage 2 independent review

Pinned audit `4bc9cc58ef8ab2f18adf84d0279931bf57466baa`

3 survived / 5 disproved / 0 vetoed

Disproved means the proposed change fails the acceptance criteria, even where the observation is accurate.

## Verification

Batch Emacs 30.1 loaded the source directly and ran cort-test-run with 16/16 passing before in-memory probes. No Keg build or CI matrix was run.

Keep all entries in api-surface.before.txt and generated mode bindings. No package, test, sample or workflow changes. No sleep or cancellation victims in the test path.

Recomputing all ten paired ratios from 10wh.md gives 1.0795x geometric mean and 0.8987x lower 95% endpoint, below 1.5x. Reject the tokenizer shortcut.

CI cancellation depends on overlapping revisions. The 8.373 runner-second estimate extrapolates four local medians. The matrix runs one test step per job and the three tags match actions.lock. No deterministic saving or lock update.

## 1. RNC boundaries depend on search case folding (survived)

`smie-base.el:78-96`

Both modes and both scan directions returned start = [separator] Include Inherit = text for `start = Include\nInherit = text` with case-fold-search enabled. With nil the separator moved between Include and Inherit. These names are case-sensitive identifiers. Both public tokenizer pairs call the same boundary predicate. Scope case-sensitive matching to that predicate and retain tests for lowercase declarations and inherit.

## 2. Escaped references are checked on the backslash (survived)

`smie-base-tests.el:193-198,229-252`

The helper reads match-beginning 0. In both modes the backslash and first letter of `\text` initially had nil faces. Allowing just escaped text through the keyword matcher in memory gave the letter font-lock-keyword-face while the slash stayed nil. All 16 cases still passed. Allowing all escaped keywords failed exactly escaped-keyword-font-lock on the definition. Keep existing checks and sample the letters of escaped references including `\attribute`. This is a test defect only.

## 3. Disabled Ada indentation case (disproved)

`smie-base-tests.el:424-492`

The commented input matches sample/RADWIMPS.adb stripped of indentation and the expected text matches the sample ignoring final whitespace. Running the input indented the first procedure se declaration to column 18 instead of 6. The active nested procedure case lacks this package spec and body. Preserve the failing example for separate Ada work. Enabling it breaks the suite and deleting it loses the expected behavior. Removing the commented provide alone adds little.

## 4. Commented grammar alternatives (survived)

`lisp/smie-base-ada.el:137-156 and lisp/smie-base-rnc-mini.el:63-71`

Limit cleanup to obsolete commented productions and precedence forms. Ada contains irrelevant RNC element and attribute rules. Mini already implements these patterns with pat plus additional operators. The reader skips the comments before smie-bnf->prec2. Preserve active delimiters, explanatory comments and Ada-specific package ideas relevant to the failing sample.

## 5. Single argument append (disproved)

`lisp/smie-base-ada.el:86-88`

The Ada 83 public constant is eq to the private list in Emacs. Single-argument append returns its last argument and runs only at initialization. The form parallels later keyword sets and the public name is a documented customization choice. No meaningful performance or correctness gain.

## 6. Shared RNC rules appear twice (disproved)

`lisp/smie-base-rnc.el:39-43,67-82,92-100 and lisp/smie-base-rnc-mini.el:39-43,53-75,85-91`

The definition body and tokenizers are already shared. Each mode exposes its own Imenu, grammar and rule bindings. Brace lookback calls distinct public aliases that consumers can advise independently. Full mode adds declaration, list and separator handling. Equal precedence literals alone do not justify coupling these interfaces.

## 7. Repeated token collection (disproved)

`smie-base-tests.el:119-125,180-187,309-314`

The 11-token case checks an extra backward call and bobp. One 7-token case captures indentation and the other starts inside a brace. The whole-buffer collector resets point and traverses sexps. A new counted helper would only relocate short loops without improving coverage or proving a speedup.

## 8. Single form progn (disproved)

`smie-base-tests.el:37-42`

Macro expansion confirms one let inside progn. Indentation and buffer extraction run once under inhibit-message. The generated callers consume the same final value. Removing the wrapper would be cosmetic.
