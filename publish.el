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

(defun site/root-prefix (plist filename)
  "Return the relative path prefix from FILENAME's directory to `:base-directory'."
  (let* ((base (file-name-as-directory
                (expand-file-name (plist-get plist :base-directory))))
         (dir (file-name-directory (expand-file-name filename)))
         (rel (file-relative-name base dir)))
    (if (member rel '("." "./"))
        ""
      (file-name-as-directory rel))))

(defun site/html-head (prefix)
  "Return page head tags using relative PREFIX."
  (format "<link rel=\"stylesheet\" href=\"%sassets/css/style.css\">" prefix))

(defconst site-nav-items
  '(("index.html" . "Home")
    ("publications.html" . "Publications"))
  "Top-level navigation links as (TARGET-HTML . LABEL) pairs.")

(defun site/current-page (plist filename)
  "Return FILENAME's published HTML path relative to `:base-directory'."
  (let* ((base (file-name-as-directory
                (expand-file-name (plist-get plist :base-directory))))
         (rel (file-relative-name (expand-file-name filename) base)))
    (concat (file-name-sans-extension rel) ".html")))

(defun site/nav-html (prefix &optional current-page)
  "Return site-wide navigation bar HTML using relative PREFIX.
When CURRENT-PAGE matches a link target, mark it with aria-current=\"page\"."
  (let ((links
         (mapconcat
          (lambda (item)
            (let* ((target (car item))
                   (label (cdr item))
                   (current-attr (if (and current-page (string= target current-page))
                                     " aria-current=\"page\""
                                   "")))
              (format "  <a href=\"%s%s\"%s>%s</a>"
                      prefix target current-attr label)))
          site-nav-items
          "\n")))
    (format "<nav class=\"site-nav\">\n%s\n</nav>" links)))

(defun site/preamble (plist)
  "Simple site-wide navigation bar."
  (let ((input (plist-get plist :input-file)))
    (if input
        (site/nav-html (site/root-prefix plist input)
                       (site/current-page plist input))
      (site/nav-html ""))))

(defun site/publish-page (plist filename pub-dir)
  "Publish an Org page with depth-aware stylesheet and navigation paths."
  (let* ((prefix (site/root-prefix plist filename))
         (current (site/current-page plist filename))
         (page-plist (append (list :html-head (site/html-head prefix)
                                   :html-preamble (site/nav-html prefix current))
                             plist)))
    (org-html-publish-to-html page-plist filename pub-dir)))

(defun site/postamble (_plist)
  "<p>Guy McCusker, Department of Computer Science, University of Bath.</p>")

(setq org-publish-project-alist
      `(("site-pages"
         :base-directory "content"
         :base-extension "org"
         :publishing-directory "public"
         :publishing-function site/publish-page
         ;; Real pages live flat in content/; #+INCLUDE fragments live one
         ;; level down in content/inc/. Keeping this non-recursive means
         ;; new fragment files never need to be added to an exclude list —
         ;; they're just invisible to the publisher by construction.
         :recursive nil
         :html-doctype "html5"
         :html-html5-fancy t
         :html-head-include-default-style nil
         :html-head-include-scripts nil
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
