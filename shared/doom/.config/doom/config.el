;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!


;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets. It is optional.

;; Doom exposes five (optional) variables for controlling fonts in Doom:
;;
;; - `doom-font' -- the primary font to use
;; - `doom-variable-pitch-font' -- a non-monospace font (where applicable)
;; - `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;; - `doom-symbol-font' -- for symbols
;; - `doom-serif-font' -- for the `fixed-pitch-serif' face
;;
;; See 'C-h v doom-font' for documentation and more examples of what they
;; accept. For example:
;;
(if (eq system-type 'darwin)
    (setq doom-font (font-spec :family "JetBrains Mono" :size 15 :weight 'semi-light)
          doom-variable-pitch-font (font-spec :family "Helvetica Neue" :size 15))
  (setq doom-font (font-spec :family "monospace" :size 15.0)
        doom-variable-pitch-font (font-spec :family "sans-serif" :size 15.0)))

(when (eq system-type 'darwin)
  (after! doom-themes
    (when (display-graphic-p)
      (set-fontset-font t 'emoji (font-spec :family "Apple Color Emoji")))))
;;
;; If you or Emacs can't find your font, use 'M-x describe-font' to look them
;; up, `M-x eval-region' to execute elisp code, and 'M-x doom/reload-font' to
;; refresh your font settings. If Emacs still can't find your font, it likely
;; wasn't installed correctly. Font issues are rarely Doom issues!

;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:
;; (setq doom-theme 'doom-one)

;; A theme is also needed when the macOS appearance hook is unavailable.
(setq doom-theme
      (if (and (boundp 'ns-system-appearance)
               (eq ns-system-appearance 'light))
          'doom-homage-white
        'doom-homage-black))

;; Auto dark mode
(add-hook 'ns-system-appearance-change-functions
          (lambda (appearance)
            (mapc #'disable-theme custom-enabled-themes)
            (pcase appearance
              ('light (load-theme 'doom-homage-white t))
              ('dark (load-theme 'doom-homage-black t)))))

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
(setq display-line-numbers-type nil)

;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-directory "~/org/")


;; Whenever you reconfigure a package, make sure to wrap your config in an
;; `with-eval-after-load' block, otherwise Doom's defaults may override your
;; settings. E.g.
;;
;;   (with-eval-after-load 'PACKAGE
;;     (setq x y))
;;
;; The exceptions to this rule:
;;
;;   - Setting file/directory variables (like `org-directory')
;;   - Setting variables which explicitly tell you to set them before their
;;     package is loaded (see 'C-h v VARIABLE' to look them up).
;;   - Setting doom variables (which start with 'doom-' or '+').
;;
;; Here are some additional functions/macros that will help you configure Doom.
;;
;; - `load!' for loading external *.el files relative to this one
;; - `add-load-path!' for adding directories to the `load-path', relative to
;;   this file. Emacs searches the `load-path' when you load packages with
;;   `require' or `use-package'.
;; - `map!' for binding new keys
;;
;; To get information about any of these functions/macros, move the cursor over
;; the highlighted symbol at press 'K' (non-evil users must press 'C-c c k').
;; This will open documentation for it, including demos of how they are used.
;; Alternatively, use `C-h o' to look up a symbol (functions, variables, faces,
;; etc).
;;
;; You can also try 'gd' (or 'C-c c d') to jump to their definition and see how
;; they are implemented.


;; macOS modifier mapping
(setq mac-command-modifier 'meta
      mac-option-modifier 'super)

;; Set file render threshold
(setq large-file-warning-threshold 100000000)

;; Org mode
(setq org-preview-latex-default-process 'dvisvgm
      org-startup-with-latex-preview nil)

;; Box cursor
(after! evil
  (setq evil-insert-state-cursor   '(box)
        evil-visual-state-cursor   '(box)
        evil-replace-state-cursor  '(box)
        evil-operator-state-cursor '(box)
        evil-emacs-state-cursor    '(box)))

;; Window focus
(add-hook 'server-after-make-frame-hook
          (lambda ()
            (select-frame-set-input-focus (selected-frame))))

;; Dashboard
(setq +dashboard-functions '(+dashboard-widget-banner))

(defvar +splash-template (file-name-concat doom-user-dir "emacs-e-template.svg"))
(defvar +splash-cache-dir (file-name-concat doom-cache-dir "theme-splashes/"))
(defvar +splash-sizes
  '((:height 300 :min-height 50 :padding (0 . 2))
    (:height 250 :min-height 42 :padding (2 . 4))
    (:height 200 :min-height 35 :padding (3 . 3))
    (:height 150 :min-height 28 :padding (3 . 3))
    (:height 100 :min-height 20 :padding (2 . 2))
    (:height 75  :min-height 15 :padding (2 . 1))
    (:height 50  :min-height 10 :padding (1 . 0))
    (:height 1   :min-height 0  :padding (0 . 0))))

(defvar +splash--state nil)

(defun +splash--face-hex (face frame)
  (let ((c (face-attribute face :foreground frame 'default)))
    (cond ((and (stringp c) (string-prefix-p "#" c)) c)
          ((stringp c)
           (when-let* ((rgb (color-values c frame)))
             (apply #'format "#%02x%02x%02x" (mapcar (lambda (v) (ash v -8)) rgb)))))))

(defun +splash-refresh-h (&rest _)
  (when-let* ((theme (car custom-enabled-themes))
              (frame (or (and (display-graphic-p (selected-frame)) (selected-frame))
                         (cl-find-if #'display-graphic-p (frame-list))))
              (spec (cl-find-if (lambda (s) (>= (frame-height frame) (plist-get s :min-height)))
                                +splash-sizes))
              (height (plist-get spec :height))
              (fg (+splash--face-hex 'default frame))
              (kw (+splash--face-hex 'font-lock-keyword-face frame))
              (state (list theme height fg kw)))
    (with-selected-frame frame
      (unless (equal state +splash--state)
      (let ((out (file-name-concat +splash-cache-dir (format "%s-e-%d.svg" theme height))))
        (unless (and (file-exists-p out) (file-newer-than-file-p out +splash-template))
          (make-directory +splash-cache-dir t)
          (with-temp-file out
            (insert-file-contents +splash-template)
            (when (re-search-forward "height=\"100\"" nil t)
              (replace-match (format "height=\"%d\"" height) t t))
            (dolist (pair `(("#111112" . ,fg) ("#1c71d8" . ,kw)))
              (goto-char (point-min))
              (while (search-forward (car pair) nil t)
                (replace-match (cdr pair) t t))))
          (image-flush (create-image out) t))
        (setq fancy-splash-image out
              +dashboard-banner-vertical-padding (plist-get spec :padding)
              +splash--state state)
        (if (and after-init-time (bound-and-true-p +dashboard-name) (get-buffer +dashboard-name))
            (+dashboard-reload 'force)
          (+dashboard-reload)))))))

(add-hook 'after-make-frame-functions #'+splash-refresh-h)
(add-hook 'window-size-change-functions #'+splash-refresh-h)
(add-hook 'doom-load-theme-hook #'+splash-refresh-h)
(add-hook 'server-after-make-frame-hook #'+splash-refresh-h)
(+splash-refresh-h)


;; Load device-local identity and mail settings outside the repository.
(load (expand-file-name "dotfiles-private/doom.el"
                        (or (getenv "XDG_CONFIG_HOME") "~/.config/")) t t)

;; Keep Customize output local as it may contain private settings.
(setq custom-file (expand-file-name "dotfiles-private/custom.el"
                                   (or (getenv "XDG_CONFIG_HOME") "~/.config/")))
(load custom-file t t)
