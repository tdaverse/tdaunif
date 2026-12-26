context("sampler documentation families")

get_rd_db <- function() {
  pkg_root <- normalizePath("../..", mustWork = FALSE)
  if (dir.exists(file.path(pkg_root, "man"))) {
    tools::Rd_db(dir = pkg_root)
  } else {
    tools::Rd_db("tdaunif")
  }
}

extract_seealso_text <- function(rd) {
  tags <- vapply(rd, function(x) attr(x, "Rd_tag"), character(1))
  idx <- which(tags == "\\seealso")
  if (length(idx) == 0L) return("")
  paste(as.character(structure(rd[idx], class = "Rd")), collapse = "")
}

collect_links <- function(node) {
  if (!is.list(node)) return(character(0))
  tag <- attr(node, "Rd_tag")
  if (!is.null(tag) && tag == "\\link") {
    return(paste(unlist(node), collapse = ""))
  }
  unlist(lapply(node, collect_links), use.names = FALSE)
}

extract_seealso_links <- function(rd) {
  tags <- vapply(rd, function(x) attr(x, "Rd_tag"), character(1))
  idx <- which(tags == "\\seealso")
  if (length(idx) == 0L) return(character(0))
  collect_links(rd[idx])
}

extract_concept_texts <- function(rd) {
  tags <- vapply(rd, function(x) attr(x, "Rd_tag"), character(1))
  idx <- which(tags == "\\concept")
  vapply(rd[idx], function(x) paste(unlist(x), collapse = ""), character(1))
}

test_that("volume-preserving and rejection samplers cross-link via @family", {
  db <- get_rd_db()

  families <- list(
    "volume-preserving samplers" = c(
      "annuli",
      "circles",
      "sphere",
      "triangles"
    ),
    "rejection samplers" = c(
      "arch-spirals",
      "ellipses",
      "klein-bottles",
      "lemniscates",
      "mobius-strips",
      "real-projective-planes",
      "tori",
      "trefoil"
    )
  )

  for (family_name in names(families)) {
    topics <- families[[family_name]]
    for (topic in topics) {
      rd_file <- paste0(topic, ".Rd")
      expect_true(rd_file %in% names(db), info = rd_file)
      rd <- db[[rd_file]]
      expect_true(family_name %in% extract_concept_texts(rd), info = rd_file)

      seealso <- extract_seealso_text(rd)
      expect_match(seealso, paste0("Other ", family_name, ":"), info = rd_file)
      links <- extract_seealso_links(rd)
      expect_false(topic %in% links, info = rd_file)
      expect_setequal(links, setdiff(topics, topic))
    }
  }
})

test_that("source roxygen blocks declare the expected @family tags", {
  pkg_root <- normalizePath("../..", mustWork = FALSE)
  r_dir <- file.path(pkg_root, "R")
  skip_if_not(dir.exists(r_dir), "Source R/ directory not available")

  expected <- list(
    "annuli.r" = "volume-preserving samplers",
    "circles.r" = "volume-preserving samplers",
    "sphere.r" = "volume-preserving samplers",
    "triangles.r" = "volume-preserving samplers",
    "archimedean-spirals.r" = "rejection samplers",
    "ellipses.r" = "rejection samplers",
    "klein-bottles.r" = "rejection samplers",
    "lemniscates.r" = "rejection samplers",
    "mobius-strips.r" = "rejection samplers",
    "real-projective-plane.r" = "rejection samplers",
    "tori.r" = "rejection samplers",
    "trefoil.r" = "rejection samplers"
  )

  for (f in names(expected)) {
    lines <- readLines(file.path(r_dir, f), warn = FALSE)
    expect_true(
      any(grepl(paste0("^#'\\s+@family\\s+", expected[[f]], "\\s*$"), lines)),
      info = f
    )
  }
})
