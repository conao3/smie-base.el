;;; smie-base.el --- Major-mode collection based on SMIE  -*- lexical-binding: t; -*-

;; Copyright (C) 2020  Naoya Yamashita

;; Author: Naoya Yamashita <conao3@gmail.com>
;; Version: 0.0.1
;; Keywords: convenience
;; Package-Requires: ((emacs "26.1"))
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

;; Major-mode collection based on SMIE.


;;; Code:

(require 'smie)

(defgroup smie-base nil
  "Major-mode collection based on SMIE."
  :group 'convenience
  :link '(url-link :tag "Github" "https://github.com/conao3/smie-base.el"))

(defconst smie-base--rnc-syntax-table
  (let ((table (make-syntax-table)))
    (modify-syntax-entry ?# "<" table)
    (modify-syntax-entry ?' "\"" table)
    (modify-syntax-entry ?\n ">" table)
    (dolist (char '(?- ?. ?: ?_))
      (modify-syntax-entry char "_" table))
    (dolist (char '(?| ?& ?= ?+ ?*))
      (modify-syntax-entry char "." table))
    table)
  "Common syntax entries for the RNC modes.")

(defconst smie-base--rnc-assignment-regexp "[|&]?=")
(defconst smie-base--rnc-identifier-regexp "\\\\?\\(?:\\sw\\|\\s_\\)+")
(defconst smie-base--rnc-definition-regexp
  (concat "\\(" smie-base--rnc-identifier-regexp "\\)[ \t\n]*"
          smie-base--rnc-assignment-regexp))
(defconst smie-base--rnc-declaration-regexp
  "\\(?:default\\|namespace\\|datatypes\\|include\\)\\_>")

(defconst smie-base--rnc-keyword-regexp
  (regexp-opt
   '("namespace" "default" "datatypes" "element" "attribute"
     "list" "mixed" "parent" "empty" "text" "notAllowed" "external"
     "grammar" "div" "include" "string" "token" "inherit")
   'symbols)
  "Regular expression matching RNC keywords.")

(defun smie-base--rnc-match-unescaped (regexp limit)
  "Search for REGEXP up to LIMIT, skipping backslash-escaped occurrences."
  (let (found)
    (while (and (not found) (re-search-forward regexp limit t))
      (unless (eq (char-before (match-beginning 0)) ?\\)
        (setq found t)))
    found))

(defun smie-base--rnc-match-keyword (limit)
  "Search for the next unescaped RNC keyword up to LIMIT."
  (smie-base--rnc-match-unescaped smie-base--rnc-keyword-regexp limit))

(defun smie-base--rnc-statement-boundary-p (prev-pos next-pos)
  "Return non-nil if PREV-POS and NEXT-POS span an RNC statement boundary."
  (and (> prev-pos (point-min))
       (> next-pos prev-pos)
       (not (eq (char-syntax (char-before prev-pos)) ?\())
       (let ((prev-tok
              (save-excursion
                (goto-char prev-pos)
                (when (memq (char-syntax (char-before)) '(?w ?_))
                  (skip-syntax-backward "w_")
                  (when (eq (char-before) ?\\)
                    (backward-char))
                  (buffer-substring-no-properties (point) prev-pos)))))
         (not (member prev-tok '("datatypes" "namespace" "default"))))
       (save-excursion
         (goto-char next-pos)
         (let ((case-fold-search nil))
           (or (looking-at smie-base--rnc-declaration-regexp)
               (and (looking-at smie-base--rnc-definition-regexp)
                    (not (looking-at "inherit\\_>"))))))))

(defun smie-base--rnc-forward-token ()
  "Move forward over the next RNC token and return it."
  (let ((start (point)))
    (forward-comment (point-max))
    (cond
     ((and (> (point) start)
           (save-excursion
             (goto-char start)
             (forward-comment -1)
             (= (point) start))
           (smie-base--rnc-statement-boundary-p start (point)))
      " ; ")
     ((or (looking-at smie-base--rnc-assignment-regexp)
          (looking-at smie-base--rnc-identifier-regexp))
      (goto-char (match-end 0))
      (match-string-no-properties 0))
     ((looking-at "\\s.")
      (forward-char)
      (match-string-no-properties 0))
     (t (smie-default-forward-token)))))

(defun smie-base--rnc-backward-token ()
  "Move backward over the previous RNC token and return it."
  (let ((start (point)))
    (forward-comment (- (point)))
    (cond
     ((smie-base--rnc-statement-boundary-p (point) start)
      " ; ")
     ((and (eq (char-before) ?=)
           (memq (char-before (1- (point))) '(?| ?&)))
      (backward-char 2)
      (buffer-substring-no-properties (point) (+ (point) 2)))
     ((and (not (bobp)) (eq (char-syntax (char-before)) ?.))
      (backward-char)
      (buffer-substring-no-properties (point) (1+ (point))))
     ((and (not (bobp)) (memq (char-syntax (char-before)) '(?w ?_)))
      (let ((end (point)))
        (skip-syntax-backward "w_")
        (when (eq (char-before) ?\\)
          (backward-char))
        (buffer-substring-no-properties (point) end)))
     (t (smie-default-backward-token)))))

(provide 'smie-base)

;; Local Variables:
;; indent-tabs-mode: nil
;; End:

;;; smie-base.el ends here
