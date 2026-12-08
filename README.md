# org-notbefore

Defer Org entries until a date. The "not before" date an entry can
be worked on — the third date an entry can carry, next to the
deadline and the scheduled date:

```
DEADLINE:   <2026-12-20 Sun>        -- must be done by this date
SCHEDULED:  <2026-12-18 Fri 14:00>  -- planned to be done at this time
:NOTBEFORE: [2026-12-18 Fri]        -- cannot be done before this date
```

An entry with a future NOTBEFORE simply stops showing up in agenda
views until its date arrives, and shows up again once the date is
reached. The entry keeps its TODO state the whole time — it *is*
the next step, it is just not doable yet.

## The idea

Availability is **computed, not stored**. An entry is available when
its TODO state is actionable *and* its NOTBEFORE date, if any, has
arrived. Nothing ever flips state on a schedule, no daemon is needed,
nothing is written to your files: the agenda computes availability
when it is built. This is the "defer date" of OmniFocus, the "wait"
date of Taskwarrior, and the "Start No Earlier Than" constraint of
project management.

That distinction matters. Org already has the other two dates, but
no field for "cannot start before":

- **DEADLINE** — must be done *by*. A real external consequence.
- **SCHEDULED** — planned to be done *at*. An intention, which can
  move. (As the Taskwarrior docs put it: scheduled is not a tickler.)
- **NOTBEFORE** — cannot be done *before*. A gate, usually set by
  something outside your lists: a vendor's window, a form that does
  not exist yet, a person who is away until a date.

Org's own author proposed adding a NOTBEFORE field for exactly this
purpose in 2009, and it never landed in core. This package is that
field, as an add-on.

## Install

With [straight.el](https://github.com/radian-software/straight.el)
or Doom Emacs:

```elisp
(package! org-notbefore
  :recipe (:host github :repo "albusshin/org-notbefore"))
```

Or with `use-package` and a manual checkout:

```elisp
(use-package org-notbefore
  :load-path "~/src/org-notbefore"
  :config (org-notbefore-mode 1))
```

Requires Emacs 27.1 and Org 9.4 or later.

## Use

Enable the hiding in every agenda view:

```
M-x org-notbefore-mode
```

Set the date on the entry at point (a time is allowed):

```
M-x org-notbefore-set        ;; prompts for a date, e.g. 2026-12-18 14:00
M-x org-notbefore-clear      ;; removes it
```

Example — a call that cannot usefully happen before a vendor's
window ends on Dec 18, planned for 2 PM that day:

```org
** NEXT Call Whirlpool again, case 24543486
   SCHEDULED: <2026-12-18 Fri 14:00>
   :PROPERTIES:
   :NOTBEFORE: [2026-12-18 Fri]
   :END:
```

The entry stays NEXT, stays out of every NEXT list until Dec 18,
and appears on Dec 18 — on the day's agenda at 2 PM, and in the
NEXT list. No cron, no timer, no state change.

To wire the hiding by hand instead of the mode:

```elisp
(setq org-agenda-skip-function-global #'org-notbefore-skip)
```

Set `org-notbefore-hide-deferred` to nil to show deferred entries
again without disabling the mode. The property name is customizable
via `org-notbefore-property`.

## Design notes

- **Storage is a property, not a planning line.** Org's parser only
  knows SCHEDULED, DEADLINE and CLOSED; a fourth planning keyword
  would mean surgery on org-element. A `:NOTBEFORE:` property in the
  drawer survives every Org tool, including mobile clients.
- **No writes, no timers.** The skip function runs when the agenda
  is built. A date arriving changes nothing on disk; it changes what
  the view computes. That is the whole point: a flip would be a write
  reifying a fact the system can just compute, and stored computed
  facts go stale.
- **One discipline.** Every view that asks "what's actionable" must
  use the computed predicate (`org-notbefore-available-p`), not the
  raw TODO state. The mode installs the predicate into
  `org-agenda-skip-function-global`, which Org consults for every
  agenda command, including custom `todo` commands.

## Known limits

- **Mobile clients don't run Elisp**, so a client like beorg will
  still list a deferred entry, with its NOTBEFORE date visible on it.
  Only Emacs computes the hiding. (beorg's Scheme support may close
  this gap later; it is out of scope for v1.)
- **Stuck projects.** `org-stuck-projects` counts a NEXT child as a
  next step whether or not it is deferred, so a project whose only
  next step is deferred does not show as stuck. That is arguably
  right — it has a next step, just not an available one — but the
  stuck list does not currently apply the predicate.
- **Setting from the agenda.** `org-notbefore-set` works in Org
  buffers; from an agenda buffer, set the property with
  `org-agenda-set-property` instead.
- **No inheritance.** A NOTBEFORE on a PROJECT does not defer its
  children (unlike OmniFocus, where defer dates inherit from the
  container). Each entry carries its own date in v1.

## Tests

```
emacs -batch -L . -l test/org-notbefore-test.el -f ert-run-tests-batch-and-exit
```

## License

GPL-3.0-or-later. See LICENSE.
