# Identify the resource archive with the package version being built.
resources_version <- read.dcf("DESCRIPTION", fields = "Version")[[1L]]
resources_archive <- paste0("ros.db.atlas-resources-", resources_version, ".zip")

# Replace generated downloads with the current installed resources.
website_assets <- "pkgdown/assets"
unlink(website_assets, recursive = TRUE)
dir.create(website_assets, recursive = TRUE, showWarnings = FALSE)
resource_directories <- c("config", "templates")
if (!all(file.copy(file.path("inst", resource_directories), website_assets,
    recursive = TRUE, overwrite = TRUE)))
  stop("Could not prepare package resource downloads.", call. = FALSE)

# Keep the archive layout identical to the installed resources.
zip::zipr(resources_archive, resource_directories, root = website_assets)

# Publish the licence linked from the website.
if (!file.copy("LICENSE", file.path(website_assets, "LICENSE"), overwrite = TRUE))
  stop("Could not prepare the website licence.", call. = FALSE)

site <- pkgdown::as_pkgdown()
local({
  # Let pkgdown render the shipped Markdown through its native home pages.
  pages <- list.files("inst/doc", pattern = "[.]md$", full.names = TRUE, recursive = TRUE)
  page_names <- basename(pages)
  indexes <- page_names == "index.md"
  page_names[indexes] <- paste0(basename(dirname(pages[indexes])), ".md")
  copies <- file.path(".github", page_names)
  if (anyDuplicated(copies) || any(file.exists(copies))) {
    stop("A Markdown page name is duplicated or already exists in .github.", call. = FALSE)
  }
  copied <- file.copy(pages, copies)
  on.exit(unlink(copies[copied]))
  if (!all(copied)) stop("Could not prepare the Markdown pages.", call. = FALSE)

  pkgdown::clean_site(site)
  pkgdown::build_site(site, new_process = FALSE, preview = FALSE,
    install = getOption("pkgdown.install", TRUE))

  # Point each source link at the installed document rather than its build copy.
  outputs <- file.path(site$dst_path, sub("[.]md$", ".html", page_names))
  for (i in seq_along(outputs)) {
    page <- readLines(outputs[[i]], warn = FALSE, encoding = "UTF-8")
    page <- gsub(copies[[i]], pages[[i]], page, fixed = TRUE)
    writeLines(page, outputs[[i]], useBytes = TRUE)
  }
})
