;;; publish.el --- org-publish configuration for guymccusker.github.io  -*- lexical-binding: t; -*-
;;
;; Usage (from repo root):
;;   emacs --batch -l publish.el --eval '(org-publish "site" t)'
;;
;; This builds the org-mode sources in content/ into static HTML under
;; public/, and copies assets/ and talks/ across unchanged. No external
;; packages beyond what ships with a recent Emacs (org-mode >= 9.5) are
;; required.

(require 'org)
(require 'ox-publish)

(setq org-export-with-section-numbers nil
      org-export-with-toc nil
      org-export-with-author nil
      org-export-with-email nil
      org-export-time-stamp-file nil
      make-backup-files nil)

;; Paths are flat relative ("assets/...", "index.html") because every
;; published page lives at the top level of public/ (site-pages is
;; non-recursive). Nested pages would need these made depth-aware.
(defconst site-html-head
  "<link rel=\"stylesheet\" href=\"assets/css/style.css\">
<link rel=\"icon\" href=\"assets/img/favicon.svg\" type=\"image/svg+xml\">")

(defconst site-nav-items
  '(("index.html" . "Home")
    ("publications.html" . "Publications"))
  "Top-level navigation links as (TARGET-HTML . LABEL) pairs.")

(defun site/preamble (info)
  "Site-wide navigation bar, marking the current page with aria-current."
  (let ((current (concat (file-name-base (or (plist-get info :input-file) ""))
                         ".html")))
    (concat "<nav class=\"site-nav\">\n"
            (mapconcat
             (lambda (item)
               (format "  <a href=\"%s\"%s>%s</a>"
                       (car item)
                       (if (string= (car item) current) " aria-current=\"page\"" "")
                       (cdr item)))
             site-nav-items
             "\n")
            "\n</nav>")))

(defun site/postamble (_plist)
  "<p>Guy McCusker, Department of Computer Science, University of Bath.</p>")

(setq org-publish-project-alist
      `(("site-pages"
         :base-directory "content"
         :base-extension "org"
         :publishing-directory "public"
         :publishing-function org-html-publish-to-html
         ;; Real pages live flat in content/; #+INCLUDE fragments live one
         ;; level down in content/inc/. Keeping this non-recursive means
         ;; new fragment files never need to be added to an exclude list —
         ;; they're just invisible to the publisher by construction.
         :recursive nil
         :html-doctype "html5"
         :html-html5-fancy t
         :html-head-include-default-style nil
         :html-head-include-scripts nil
         :html-head ,site-html-head
         :html-preamble site/preamble
         :html-postamble site/postamble
         :section-numbers nil
         :with-toc nil)

        ("site-assets"
         :base-directory "assets"
         :base-extension "css\\|js\\|png\\|jpe?g\\|gif\\|svg\\|woff2?\\|ico\\|pdf"
         :publishing-directory "public/assets"
         :publishing-function org-publish-attachment
         :recursive t)

        ("site-talks"
         :base-directory "talks"
         :base-extension "html\\|css\\|js\\|png\\|jpe?g\\|gif\\|svg\\|pdf\\|woff2?\\|ttf\\|eot"
         :exclude "reveal\\.js/\\(test\\|examples\\|\\.github\\|js\\|css\\)/\\|reveal\\.js/\\(gulpfile\\.js\\|demo\\.html\\|index\\.html\\)\\|lecture-preamble-light\\.html$"
         :publishing-directory "public/talks"
         :publishing-function org-publish-attachment
         :recursive t)

        ("site" :components ("site-pages" "site-assets" "site-talks"))))

(provide 'publish)
;;; publish.el ends here
