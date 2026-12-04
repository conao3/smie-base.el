;;; smie-base-rnc.el --- Major-mode for RNC of SMIE collection  -*- lexical-binding: t; -*-

;; Copyright (C) 2020  Naoya Yamashita

;; Author: Naoya Yamashita <conao3@gmail.com>
;; URL: https://github.com/conao3/smie-base.el

;; This program is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <http://www.gnu.org/licenses/>.

;;; Commentary:

;; Major-mode for RNC of SMIE collection.


;;; Code:

(require 'smie-base)

(defgroup smie-base-rnc nil
  "Major-mode for RNC of SMIE collection."
  :group 'convenience
  :link '(url-link :tag "Github" "https://github.com/conao3/smie-base.el"))

(defconst smie-base-rnc-syntax-table
  (copy-syntax-table smie-base--rnc-syntax-table)
  "A `syntax-table' for `smie-base-rnc-mode'.")

(defconst smie-base-rnc--def-regexp
  (concat "^[ \t]*" smie-base--rnc-definition-regexp))

(defconst smie-base-rnc-imenu-generic-expression
  `((nil ,smie-base-rnc--def-regexp 1))
  "A `imenu-generic-expression' for `smie-base-rnc-mode'.")

(defconst smie-base-rnc-font-lock-keywords
  `((,(regexp-opt
       '("namespace" "default" "datatypes" "element" "attribute"
         "list" "mixed" "parent" "empty" "text" "notAllowed" "external"
         "grammar" "div" "include" ;; "start"
         "string" "token" "inherit")
       'symbols)
     . font-lock-keyword-face)
    (,smie-base-rnc--def-regexp
     (1 font-lock-function-name-face))
    ("attribute[ \t\n]+\\([^ ]+\\)"
     (1 'nxml-attribute-local-name))
    ;; FIXME: We'd like to use nxml-element-local-name for element names,
    ;; but by default this looks exactly like font-lock-function-name-face,
    ;; which we want to use for local pattern definitions.
    ;; ("element[ \t\n]+\\([^ ]+\\)" (1 'nxml-element-local-name))
    )
  "A `font-lock-keywords' for `smie-base-rnc-mode'.
Taken from the grammar in http://relaxng.org/compact-20021121.html")

(defconst smie-base-rnc-smie-grammar
  (smie-prec2->grammar
   (smie-bnf->prec2
    '((id)
      (args (id) ("{" pattern "}"))
      (decls (id "=" pattern) (id "|=" pattern) (id "&=" pattern)
             (decls " ; " decls))
      (pattern ("element" args)
               ("attribute" args)
               (pattern "," pattern)
               (pattern "|" pattern)
               (pattern "&" pattern)
               (pattern "?")
               (pattern "+")
               (pattern "*")))
    ;; Resolve precedence ambiguities.
    '((assoc " ; ") (nonassoc "=" "|=" "&="))
    '((assoc "," "|" "&") (nonassoc "?" "+" "*"))))
  "A smie-grammar for `smie-base-rnc-mode'.")

(defalias 'smie-base-rnc-smie-forward-token #'smie-base--rnc-forward-token)
(defalias 'smie-base-rnc-smie-backward-token #'smie-base--rnc-backward-token)

(defun smie-base-rnc-smie-rules (kind token)
  "A smie-rules for `smie-base-rnc-mode'.
TOKEN is recognized as KIND."
  (pcase (cons kind token)
    (`(:list-intro . "element") t)
    (`(:elem . empty-line-token) " ; ") ; newline indent
    (`(:before . ,(or "include" "default" "namespace" "datatypes")) 0)
    (`(:before . "{")
     (save-excursion
       (smie-base-rnc-smie-backward-token)
       (when (member (smie-base-rnc-smie-backward-token)
                     '("element" "attribute"))
         `(column . ,(smie-indent-virtual)))))
    (`(:after . ,(or "=" "|=" "&=")) smie-indent-basic)
    (`(:before . ,(or "|" "&" ","))
     (and (smie-rule-bolp) (smie-rule-parent-p "(" "{") (smie-rule-parent)))
    (`(,_ . " ; ") (smie-rule-separator kind))))

(define-derived-mode smie-base-rnc-mode prog-mode "sb-RNC"
  "Major-mode for RNC of SMIE collection."
  :syntax-table smie-base-rnc-syntax-table
  (setq-local comment-start "#")
  (setq-local font-lock-defaults '(smie-base-rnc-font-lock-keywords))
  (setq-local imenu-generic-expression smie-base-rnc-imenu-generic-expression)
  (smie-setup smie-base-rnc-smie-grammar #'smie-base-rnc-smie-rules
              :forward-token #'smie-base-rnc-smie-forward-token
              :backward-token #'smie-base-rnc-smie-backward-token))

(provide 'smie-base-rnc)

;; Local Variables:
;; indent-tabs-mode: nil
;; End:

;;; smie-base-rnc.el ends here
