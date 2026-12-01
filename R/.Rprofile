# CRAN has no Linux binaries; Posit Package Manager serves portable
# manylinux_2_28 binaries (glibc >= 2.28). macOS keeps plain CRAN.
local({
  repo <- "https://cloud.r-project.org"
  if (Sys.info()[["sysname"]] == "Linux") {
    repo <- "https://packagemanager.posit.co/cran/__linux__/manylinux_2_28/latest"
    # Posit picks the binary from the R version and platform in the user agent
    options(HTTPUserAgent = sprintf(
      "R/%s R (%s)", getRversion(),
      paste(getRversion(), R.version$platform, R.version$arch, R.version$os)
    ))
  }
  r <- getOption("repos")
  r["CRAN"] <- repo
  options(repos = r)
})
