;;; org-notbefore-test.el --- Tests for org-notbefore  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Tian Xin

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;;; Commentary:

;; Run with: emacs -batch -L . -l test/org-notbefore-test.el
;;           -f ert-run-tests-batch-and-exit

;;; Code:

(require 'ert)
(require 'org-notbefore)

(ert-deftest org-notbefore-deferred-future ()
  "An entry with a future NOTBEFORE is deferred."
  (with-temp-buffer
    (org-mode)
    (insert "* TODO Call Whirlpool\n:PROPERTIES:\n:NOTBEFORE: [2999-01-01 Fri]\n:END:\n")
    (goto-char (point-min))
    (should (org-notbefore-deferred-p))
    (should-not (org-notbefore-available-p))))

(ert-deftest org-notbefore-deferred-past ()
  "An entry with a past NOTBEFORE is available."
  (with-temp-buffer
    (org-mode)
    (insert "* TODO Call Whirlpool\n:PROPERTIES:\n:NOTBEFORE: [2000-01-01 Sat]\n:END:\n")
    (goto-char (point-min))
    (should-not (org-notbefore-deferred-p))
    (should (org-notbefore-available-p))))

(ert-deftest org-notbefore-deferred-absent ()
  "An entry without NOTBEFORE is available."
  (with-temp-buffer
    (org-mode)
    (insert "* TODO Call Whirlpool\n")
    (goto-char (point-min))
    (should-not (org-notbefore-deferred-p))
    (should (org-notbefore-available-p))))

(ert-deftest org-notbefore-deferred-invalid ()
  "An invalid NOTBEFORE value is ignored, not an error."
  (with-temp-buffer
    (org-mode)
    (insert "* TODO Call Whirlpool\n:PROPERTIES:\n:NOTBEFORE: not-a-date\n:END:\n")
    (goto-char (point-min))
    (should-not (org-notbefore-deferred-p))
    (should (org-notbefore-available-p))))

(ert-deftest org-notbefore-deferred-datetime ()
  "A NOTBEFORE with a time defers until that time."
  (with-temp-buffer
    (org-mode)
    (insert "* TODO Call Whirlpool\n:PROPERTIES:\n:NOTBEFORE: [2999-01-01 Fri 14:00]\n:END:\n")
    (goto-char (point-min))
    (should (org-notbefore-deferred-p))))

(ert-deftest org-notbefore-set-and-clear ()
  "Setting writes the property; clearing removes it."
  (with-temp-buffer
    (org-mode)
    (insert "* TODO Call Whirlpool\n")
    (goto-char (point-min))
    (org-notbefore-set (encode-time 0 0 14 18 12 2026))
    (should (equal (org-entry-get nil "NOTBEFORE") "[2026-12-18 Fri 14:00]"))
    (should (org-notbefore-deferred-p))
    (org-notbefore-set (encode-time 0 0 0 18 12 2026))
    (should (equal (org-entry-get nil "NOTBEFORE") "[2026-12-18 Fri]"))
    (org-notbefore-clear)
    (should-not (org-entry-get nil "NOTBEFORE"))
    (should (org-notbefore-available-p))))

(ert-deftest org-notbefore-skip-deferred ()
  "The skip function returns a position for deferred entries."
  (with-temp-buffer
    (org-mode)
    (insert "* TODO Call Whirlpool\n:PROPERTIES:\n:NOTBEFORE: [2999-01-01 Fri]\n:END:\nBody text.\n* TODO Other task\n")
    (goto-char (point-min))
    (let ((pos (org-notbefore-skip)))
      (should pos)
      (should (> pos (point))))))

(ert-deftest org-notbefore-skip-available ()
  "The skip function returns nil for available entries."
  (with-temp-buffer
    (org-mode)
    (insert "* TODO Call Whirlpool\n:PROPERTIES:\n:NOTBEFORE: [2000-01-01 Sat]\n:END:\nBody text.\n* TODO Other task\n")
    (goto-char (point-min))
    (should-not (org-notbefore-skip))))

(ert-deftest org-notbefore-mode-installs-skip ()
  "Enabling the mode installs the skip function; disabling restores."
  (let ((org-agenda-skip-function-global nil))
    (unwind-protect
        (progn
          (org-notbefore-mode 1)
          (should (eq org-agenda-skip-function-global #'org-notbefore-skip))
          (org-notbefore-mode -1)
          (should (null org-agenda-skip-function-global)))
      (org-notbefore-mode -1))))

;;; org-notbefore-test.el ends here
