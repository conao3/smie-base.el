# Stage 1 audit

Full review covers smie-base.el, all three lisp modules, smie-base-tests.el, Keg, Makefile, the workflow and lock, sample-1.rnc and 66 RADWIMPS examples including Scratch project.json. Samples are separate examples outside the package and test runner.

All 16 active cases have falsifiable expectations. No fixed sleeps, victim processes or redundant callback wrappers found. Token aliases preserve public names. Matcher adapters supply the Font Lock signature. No standalone comments merely restating executable steps warrant removal.

Ten runs pass all 16 cases. See [timings](baseline.json) and [public names](api-surface.before.txt). Findings require independent review before edits.

## 1. RNC boundaries depend on search case folding

smie-base.el:78-96 (bug)

In either RNC mode, insert `start = Include\nInherit = text` with a real newline and call the forward tokenizer seven times from point-min. Default case-fold-search inserts the separator before Include and omits it before Inherit. Binding it to nil puts the separator only before Inherit. Both capitalized names are identifiers. Check both directions with case-sensitive declaration and inherit matches.

## 2. Escaped references are checked on the backslash

smie-base-tests.el:193-198,229-252 (test gap)

The face helper samples match-beginning. Allowing only escaped text through the keyword matcher in memory leaves all 16 tests green, even though the letters in `\text` can receive the keyword face. Allowing every escaped keyword fails escaped-keyword-font-lock on the definition. Keep the test and check the first letter after each escape as well.

## 3. Disabled Ada indentation case

smie-base-tests.el:424-492 (inactive code)

The commented RADWIMPS input and expected output register no test. Compare with sample/RADWIMPS.adb before deciding whether to activate the nested package case. The commented provide also has no effect.

## 4. Commented grammar alternatives

lisp/smie-base-ada.el:137-156 and lisp/smie-base-rnc-mini.el:63-71 (inactive code)

Ada includes inactive package and expression productions, RNC patterns and precedence lists. Mini repeats inactive pattern rules. Only the active forms reach smie-bnf->prec2.

## 5. Single argument append

lisp/smie-base-ada.el:86-88 (redundant operation)

The Ada 83 constant uses append with one list. This returns the identical list without copying. Preserve the public constant.

## 6. Shared RNC rules appear twice

lisp/smie-base-rnc.el:39-43,67-82,92-100 and lisp/smie-base-rnc-mini.el:39-43,53-75,85-91 (duplication)

Both modes anchor the same definition pattern, use the same precedence lists and look back two tokens for brace alignment. Preserve separate mode entry points and the full mode declaration and separator behavior.

## 7. Repeated token collection

smie-base-tests.el:119-125,180-187,309-314 (duplication)

Three fixtures push a fixed count of tokens in both directions and reverse the forward list. A shared count-based helper must preserve point and the separate beginning-of-buffer check. The whole-buffer helper skips sexps and has different semantics.

## 8. Single form progn

smie-base-tests.el:37-42 (redundant form)

The indentation macro wraps one let in progn. The let already returns the buffer substring.
