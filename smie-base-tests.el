;;; smie-base-tests.el --- Test definitions for smie-base  -*- lexical-binding: t; -*-

;; Copyright (C) 2019  Naoya Yamashita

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

;; Test definitions for `smie-base'.


;;; Code:

(require 'cort)
(require 'imenu)
(require 'smie-base)
(require 'smie-base-rnc)
(require 'smie-base-rnc-mini)
(require 'smie-base-ada)

(setq-default indent-tabs-mode nil)

(defmacro cort--buffer-string-with-indent ()
  "Return the buffer contents after indenting the entire buffer."
  `(progn
     (let ((inhibit-message t))
       (indent-region (point-min) (point-max))
       (buffer-substring-no-properties (point-min) (point-max)))))

(defmacro cort-deftest--major-mode-indent (name mode testlst)
  "Define a test case with the NAME for MODE.
TESTLST is list of (GIVEN EXPECT)."
  (declare (indent 2))
  `(cort-deftest ,name
     (cort-generate :equal
       ',(mapcar
          (lambda (elm)
            `((with-temp-buffer
                (insert ,(car elm))
                (,(eval mode))
                (cort--buffer-string-with-indent))
              ,(cadr elm)))
          (eval testlst)))))


;;; smie-base-rnc-mini

(cort-deftest--major-mode-indent smie-base-rnc-mini/sample-1
    #'smie-base-rnc-mini-mode
  '(("\
datatypes xsd = \"http://www.w3.org/2001/XMLSchema-datatypes\"

start = element recettes { recettes }

recettes = recette+ |
element group {
attribute nom { string },
recettes
}

recette = element recette {
attribute nom { string },
attribute photo { xsd:anyURI }? ,
ingredients,
etapes
}"
     "\
datatypes xsd = \"http://www.w3.org/2001/XMLSchema-datatypes\"

start = element recettes { recettes }

recettes = recette+ |
           element group {
               attribute nom { string },
               recettes
           }

recette = element recette {
              attribute nom { string },
              attribute photo { xsd:anyURI }? ,
              ingredients,
              etapes
          }")))


(defun smie-base-tests--in-rnc-modes (source check)
  "Run CHECK with SOURCE in each RNC mode and return both results."
  (mapcar (lambda (mode)
            (with-temp-buffer
              (funcall mode)
              (insert source)
              (goto-char (point-min))
              (funcall check)))
          '(smie-base-rnc-mode smie-base-rnc-mini-mode)))

(cort-deftest smie-base-rnc/definition-tokens
  '((:equal
     (smie-base-tests--in-rnc-modes
      "# First definition
one=text
# More definitions
_two|=empty
three-part.name&=text"
      (lambda ()
        (let (forward backward)
          (dotimes (_ 11)
            (push (funcall smie-forward-token-function) forward))
          (dotimes (_ 11)
            (push (funcall smie-backward-token-function) backward))
          (list (nreverse forward) backward
                (equal (funcall smie-backward-token-function) "") (bobp)))))
     (let ((tokens '("one" "=" "text" " ; " "_two" "|=" "empty"
                     " ; " "three-part.name" "&=" "text")))
       (make-list 2 (list tokens tokens t t))))))

(cort-deftest smie-base-rnc/indent-and-navigate
  '((:equal
     (smie-base-tests--in-rnc-modes
      "foo = text
_foo |= element entry {
attribute title { text },
text
}
_bar &= empty
sibling = text
"
      (lambda ()
        (let ((contents (cort--buffer-string-with-indent)))
          (search-forward "{")
          (backward-char)
          (let ((opening (point)))
            (forward-sexp)
            (let ((closing (char-before)))
              (backward-sexp)
              (list contents closing (= (point) opening)))))))
     (make-list 2 (list "foo = text
_foo |= element entry {
            attribute title { text },
            text
        }
_bar &= empty
sibling = text
"
                       ?\} t)))))

(cort-deftest smie-base-rnc/incomplete-block
  '((:equal
     (smie-base-tests--in-rnc-modes
      "item = element entry {\ntext\n"
      (lambda ()
        (cort--buffer-string-with-indent)
        (search-forward "{")
        (backward-char)
        (condition-case nil
            (forward-sexp)
          (scan-error 'unmatched-brace))))
     '(unmatched-brace unmatched-brace))))

(cort-deftest smie-base-rnc/escaped-identifiers
  '((:equal
     (smie-base-tests--in-rnc-modes
      "root = empty
\\element = \\attribute
"
      (lambda ()
        (let ((debug-on-error t)
              forward backward)
          (let ((contents (cort--buffer-string-with-indent)))
            (dotimes (_ 7)
              (push (funcall smie-forward-token-function) forward))
            (dotimes (_ 7)
              (push (funcall smie-backward-token-function) backward))
            (list contents (nreverse forward) backward)))))
     (let ((tokens '("root" "=" "empty" " ; " "\\element" "=" "\\attribute")))
       (make-list 2 (list "root = empty\n\\element = \\attribute\n"
                         tokens tokens))))))


(defun smie-base-tests--face-at (text)
  "Return the face at the first occurrence of TEXT."
  (save-excursion
    (goto-char (point-min))
    (search-forward text)
    (get-text-property (match-beginning 0) 'face)))

(cort-deftest smie-base-rnc/quoted-literals
  '((:equal
     (smie-base-tests--in-rnc-modes
      "first = 'a # word'
second = \"b # word\"
# real comment
last = text
"
      (lambda ()
        (font-lock-ensure)
        (search-forward " = ")
        (let ((start (point)))
          (forward-sexp)
          (let ((literal (buffer-substring-no-properties start (point))))
            (backward-sexp)
            (list literal (= (point) start)
                  (mapcar
                   (lambda (_)
                     (search-forward "# ")
                     (list (and (nth 3 (syntax-ppss)) t)
                           (and (nth 4 (syntax-ppss)) t)
                           (get-text-property (point) 'face)))
                   '(single double comment)))))))
     (make-list 2
                '("'a # word'" t
                  ((t nil font-lock-string-face)
                   (t nil font-lock-string-face)
                   (nil t font-lock-comment-face)))))))

(cort-deftest smie-base-rnc/escaped-keyword-font-lock
  '((:equal
     (smie-base-tests--in-rnc-modes
      "\\element = \\text | \\attribute
root = element node { text }
"
      (lambda ()
        (font-lock-ensure)
        (mapcar #'smie-base-tests--face-at
                '("\\element" "\\text" "text" "\\attribute" "attribute"
                  "element node" "text }"))))
     (make-list 2 '(font-lock-function-name-face nil nil nil nil
                    font-lock-keyword-face font-lock-keyword-face)))))

(cort-deftest smie-base-rnc/attribute-font-lock
  '((:equal
     (with-temp-buffer
       (smie-base-rnc-mode)
       (insert "root = element node { attribute xml:lang{text}, \\attribute }")
       (font-lock-ensure)
       (mapcar #'smie-base-tests--face-at '("xml:lang" "{" "{text}" "\\attribute")))
     (list (if (facep 'nxml-attribute-local-name)
               'nxml-attribute-local-name
             'font-lock-variable-name-face)
           nil nil nil))))

(defun smie-base-tests--collect-rnc-tokens ()
  "Collect forward and backward RNC token streams from current buffer."
  (goto-char (point-min))
  (let (forward backward)
    (while (not (eobp))
      (let ((tok (funcall smie-forward-token-function)))
        (if (not (equal tok ""))
            (push tok forward)
          (unless (eobp)
            (let ((pos (point)))
              (forward-sexp 1)
              (push (buffer-substring-no-properties pos (point)) forward))))))
    (while (not (bobp))
      (let ((tok (funcall smie-backward-token-function)))
        (if (not (equal tok ""))
            (push tok backward)
          (unless (bobp)
            (let ((pos (point)))
              (backward-sexp 1)
              (push (buffer-substring-no-properties (point) pos) backward))))))
    (list (nreverse forward) backward)))

(cort-deftest smie-base-rnc/declaration-tokens-and-indent
  '((:equal
     (smie-base-tests--in-rnc-modes
      "datatypes xsd = \"http://www.w3.org/2001/XMLSchema-datatypes\"
namespace rng = \"http://relaxng.org/ns/structure/1.0\"
default namespace = \"http://example.com\"
include \"other.rnc\" inherit = rng
start = text
"
      (lambda ()
        (let ((contents (cort--buffer-string-with-indent)))
          (cons contents (smie-base-tests--collect-rnc-tokens)))))
     (let ((expected
            "datatypes xsd = \"http://www.w3.org/2001/XMLSchema-datatypes\"
namespace rng = \"http://relaxng.org/ns/structure/1.0\"
default namespace = \"http://example.com\"
include \"other.rnc\" inherit = rng
start = text
")
           (tokens
            '("datatypes" "xsd" "=" "\"http://www.w3.org/2001/XMLSchema-datatypes\""
              " ; " "namespace" "rng" "=" "\"http://relaxng.org/ns/structure/1.0\""
              " ; " "default" "namespace" "=" "\"http://example.com\""
              " ; " "include" "\"other.rnc\"" "inherit" "=" "rng"
              " ; " "start" "=" "text")))
       (make-list 2 (list expected tokens tokens))))))

(cort-deftest smie-base-rnc/brace-boundary-tokens
  '((:equal
     (smie-base-tests--in-rnc-modes
      "grammar {\nstart = text\nfoo = empty\n}\n"
      (lambda ()
        (search-forward "{")
        (let (forward backward)
          (dotimes (_ 7)
            (push (funcall smie-forward-token-function) forward))
          (dotimes (_ 7)
            (push (funcall smie-backward-token-function) backward))
          (list (nreverse forward) backward))))
     (let ((tokens '("start" "=" "text" " ; " "foo" "=" "empty")))
       (make-list 2 (list tokens tokens))))))

(cort-deftest smie-base-rnc/case-sensitive-boundary-tokens
  '((:equal
     (smie-base-tests--in-rnc-modes
      "start = Include\nInherit = text\n"
      (lambda ()
        (let ((case-fold-search t))
          (smie-base-tests--collect-rnc-tokens))))
     (let ((tokens '("start" "=" "Include" " ; " "Inherit" "=" "text")))
       (make-list 2 (list tokens tokens))))))

(cort-deftest smie-base-rnc-mini/associative-separator
  '((:equal
     (let ((entry (assoc " ; " smie-base-rnc-mini-smie-grammar)))
       (and (integerp (nth 1 entry))
            (= (nth 1 entry) (nth 2 entry))))
     t)))

;;; smie-base-ada

(cort-deftest smie-base-ada/comment-syntax
  '((:equal
     (with-temp-buffer
       (smie-base-ada-mode)
       (insert "-- begin\n")
       (list comment-start (nth 4 (syntax-ppss (1- (point))))))
     '("-- " t))))

(cort-deftest--major-mode-indent smie-base-ada/function-body
    #'smie-base-ada-mode
  '(("function Next (N : in Integer) return Integer is
-- Declarations
begin
return N;
end Next;
"
     "function Next (N : in Integer) return Integer is
   -- Declarations
begin
   return N;
end Next;
")))

(cort-deftest--major-mode-indent smie-base-ada/mixed-case-keywords
    #'smie-base-ada-mode
  '(("PROCEDURE Main IS
Value : Integer;
BeGiN
NULL;
END Main;
"
     "PROCEDURE Main IS
   Value : Integer;
BeGiN
   NULL;
END Main;
")))

(cort-deftest--major-mode-indent smie-base-ada/multi-statement-body
    #'smie-base-ada-mode
  '(("procedure Outer is
X : Integer := 1;
Y : Integer := 2;
procedure Inner is
A : Integer;
B : Integer;
begin
A := 1;
B := A;
end Inner;
begin
Inner;
X := Y;
end Outer;
"
     "procedure Outer is
   X : Integer := 1;
   Y : Integer := 2;
   procedure Inner is
      A : Integer;
      B : Integer;
   begin
      A := 1;
      B := A;
   end Inner;
begin
   Inner;
   X := Y;
end Outer;
")))


(cort-deftest smie-base-ada/font-lock-and-imenu
  '((:equal
     (with-temp-buffer
       (smie-base-ada-mode)
       (insert "PROCEDURE Main (N : Integer) IS
FUNCTION Next RETURN Integer;
PACKAGE BODY Parent.Child IS
package Helpers is
not overriding procedure Adjust;
procedureNoSpace is
-- procedure Commented is
")
       (font-lock-ensure)
       (list (mapcar #'smie-base-tests--face-at
                     '("PROCEDURE" "Main" "FUNCTION" "Next" "Parent.Child"
                       "Adjust" "procedureNoSpace" "Commented"))
             (sort (mapcar #'car
                           (imenu--generic-function imenu-generic-expression))
                   #'string<)))
     '((font-lock-keyword-face font-lock-function-name-face
        font-lock-keyword-face font-lock-function-name-face
        font-lock-function-name-face font-lock-function-name-face
        nil font-lock-comment-face)
       ("Adjust" "Helpers" "Main" "Next" "Parent.Child")))))

;; (cort-deftest--major-mode-indent smie-base-ada/RADWIMPS
;;     #'smie-base-ada-mode
;;   '(("\
;; with Ada.Text_IO;
;; use Ada.Text_IO;

;; procedure RADWIMPS is
;; package Rad_Package is
;; type Rad is tagged null record;

;; procedure se(Self: in Rad);

;; function t_hen(Self: in Rad) return Rad;
;; end Rad_Package;

;; package body Rad_Package is
;; procedure se(Self: in Rad) is
;; begin
;; put_line(\"世\");
;; end se;

;; function t_hen(Self: in Rad) return Rad is
;; begin
;; put(\"前\");
;; return Self;
;; end t_hen;
;; end Rad_Package;

;; use Rad_Package;

;; RADWIMPS: Rad;
;; begin
;; RADWIMPS.t_hen.t_hen.t_hen.se;
;; end RADWIMPS;
;; "
;;      "\
;; with Ada.Text_IO;
;; use Ada.Text_IO;

;; procedure RADWIMPS is
;;    package Rad_Package is
;;       type Rad is tagged null record;

;;       procedure se(Self: in Rad);

;;       function t_hen(Self: in Rad) return Rad;
;;    end Rad_Package;

;;    package body Rad_Package is
;;       procedure se(Self: in Rad) is
;;       begin
;;          put_line(\"世\");
;;       end se;

;;       function t_hen(Self: in Rad) return Rad is
;;       begin
;;          put(\"前\");
;;          return Self;
;;       end t_hen;
;;    end Rad_Package;

;;    use Rad_Package;

;;    RADWIMPS: Rad;
;; begin
;;    RADWIMPS.t_hen.t_hen.t_hen.se;
;; end RADWIMPS;")))

;; (provide 'smie-base-tests)

;; Local Variables:
;; indent-tabs-mode: nil
;; End:

;;; smie-base-tests.el ends here
