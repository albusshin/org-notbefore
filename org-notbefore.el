;;; org-notbefore.el --- Defer Org entries until a date  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Tian Xin

;; Author: Tian Xin <albusshin@gmail.com>
;; Maintainer: Tian Xin <albusshin@gmail.com>
;; Version: 0.1.0
;; Package-Requires: ((emacs "27.1") (org "9.4"))
;; Keywords: outlines, calendar, tasks
;; URL: https://github.com/albusshin/org-notbefore

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.
;;
;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; `org-notbefore' adds a "not before" date to Org entries: the
;; earliest date an entry can be worked on.  It is the third date an
;; entry can carry, next to the deadline (must be done by) and the
;; scheduled date (planned to be done at):
;;
;;   DEADLINE:   <2026-12-20 Sun>        -- must be done by this date
;;   SCHEDULED:  <2026-12-18 Fri 14:00>  -- planned to be done at this time
;;   :NOTBEFORE: [2026-12-18 Fri]        -- cannot be done before this date
;;
;; Availability is computed, not stored: an entry is available when
;; its TODO state is actionable and its NOTBEFORE date, if any, has
;; arrived.  Nothing ever flips state on a schedule and no daemon is
;; needed -- the agenda simply stops showing the entry until its date,
;; and shows it again once the date arrives.  This is the "defer date"
;; of OmniFocus, the "wait" date of Taskwarrior, and the "Start No
;; Earlier Than" constraint of project management.  Org itself has no
;; field for this; Carsten Dominik proposed adding a NOTBEFORE field
;; for exactly this purpose in 2009, and it never landed in core.
;;
;; Usage:
;;
;;   (org-notbefore-mode 1)
;;
;; enables hiding of deferred entries in every agenda view.  Or set
;; `org-agenda-skip-function-global' to `org-notbefore-skip' by hand.
;; `M-x org-notbefore-set' prompts for a date (a time is allowed) and
;; writes it as the NOTBEFORE property of the entry at point;
;; `M-x org-notbefore-clear' removes it.
;;
;; The date is stored as a property, not as a planning line: Org's
;; parser only knows SCHEDULED, DEADLINE and CLOSED, so a fourth
;; planning keyword would mean surgery on org-element.  A property
;; survives every Org tool, including mobile clients that do not run
;; Elisp -- though only Emacs can compute the hiding; a mobile client
;; will still list the entry, with its date visible on it.

;;; Code:

(require 'org)
(require 'org-agenda)

(defgroup org-notbefore nil
  "Defer Org entries until a NOTBEFORE date."
  :group 'org
  :prefix "org-notbefore-")

(defcustom org-notbefore-property "NOTBEFORE"
  "Property holding the earliest date an entry can be worked on.
The value is an Org timestamp, active or inactive, e.g.
\"[2026-12-18 Fri]\" or \"[2026-12-18 Fri 14:00]\".  A date
without a time means the entry becomes available at the start of
that day."
  :group 'org-notbefore
  :type 'string)

(defcustom org-notbefore-hide-deferred t
  "When non-nil, `org-notbefore-skip' hides deferred entries.
Set it to nil to show deferred entries in agenda views again
without disabling `org-notbefore-mode'."
  :group 'org-notbefore
  :type 'boolean)

(defvar org-notbefore--previous-skip-function nil
  "Value of `org-agenda-skip-function-global' before `org-notbefore-mode'.")

(defun org-notbefore-get (&optional pom)
  "Return the NOTBEFORE time of the entry at POM, or nil.
POM defaults to point.  The value is an Emacs time value, or nil
when the entry has no NOTBEFORE property or its value is not a
valid Org timestamp."
  (let ((value (org-entry-get pom org-notbefore-property)))
    (when value
      (ignore-errors (org-time-string-to-time value)))))

(defun org-notbefore-deferred-p (&optional pom)
  "Non-nil when the entry at POM cannot be worked on yet.
That is, when it has a NOTBEFORE date later than now.  POM
defaults to point."
  (let ((time (org-notbefore-get pom)))
    (and time (time-less-p (current-time) time))))

(defun org-notbefore-available-p (&optional pom)
  "Non-nil when the entry at POM can be worked on now.
An entry is available when it has no NOTBEFORE date, or its
NOTBEFORE date has arrived.  POM defaults to point."
  (not (org-notbefore-deferred-p pom)))

;;;###autoload
(defun org-notbefore-set (date)
  "Set the NOTBEFORE date of the current entry to DATE.
DATE is an Emacs time value, as returned by `org-read-date'.
With a date only, the entry becomes available at the start of
that day; with a time, at that time."
  (interactive (list (org-read-date nil t nil "Defer until: ")))
  (org-entry-put nil org-notbefore-property
                 (if (equal (format-time-string "%H:%M" date) "00:00")
                     (format-time-string "[%Y-%m-%d %a]" date)
                   (format-time-string "[%Y-%m-%d %a %H:%M]" date))))

;;;###autoload
(defun org-notbefore-clear ()
  "Remove the NOTBEFORE date of the current entry."
  (interactive)
  (org-entry-delete nil org-notbefore-property))

(defun org-notbefore-skip ()
  "Skip the current entry if it is deferred by its NOTBEFORE date.
Returns the end position of the entry when it is deferred, nil
otherwise.  Suitable for `org-agenda-skip-function' and
`org-agenda-skip-function-global'."
  (when (and org-notbefore-hide-deferred
             (org-notbefore-deferred-p))
    (save-excursion (org-end-of-subtree t))))

;;;###autoload
(define-minor-mode org-notbefore-mode
  "Hide entries deferred by NOTBEFORE from agenda views.
When enabled, `org-agenda-skip-function-global' skips entries
whose NOTBEFORE date is in the future.  Availability is computed
when the agenda is built: nothing is written to your files and no
timer is needed.  An entry whose date has arrived simply shows up
again."
  :global t
  :group 'org-notbefore
  (if org-notbefore-mode
      (let ((prev org-agenda-skip-function-global))
        (cond
         ((null prev)
          (setq org-notbefore--previous-skip-function nil
                org-agenda-skip-function-global #'org-notbefore-skip))
         ((functionp prev)
          (setq org-notbefore--previous-skip-function prev
                org-agenda-skip-function-global
                (lambda () (or (org-notbefore-skip) (funcall prev)))))
         (t
          (setq org-notbefore-mode nil)
          (user-error "org-notbefore: `org-agenda-skip-function-global' holds a form, not a function; compose it manually"))))
    (setq org-agenda-skip-function-global
          org-notbefore--previous-skip-function)))

(provide 'org-notbefore)
;;; org-notbefore.el ends here
