# Posit Public Package Manager: precompiled CRAN binaries for Debian {{ .chezmoi.osRelease.versionID }} ({{ .chezmoi.osRelease.versionCodename }}).
# Packages without a binary (and all Bioconductor packages) fall back to building from source.
# The user agent tells Posit which R version and platform to serve binaries for.
local({
    options(
        repos = c(CRAN = "https://packagemanager.posit.co/cran/__linux__/{{ .chezmoi.osRelease.versionCodename }}/latest"),
        BioC_mirror = "https://packagemanager.posit.co/bioconductor/latest",
        HTTPUserAgent = sprintf("R/%s R (%s)", getRversion(),
            paste(getRversion(), R.version["platform"], R.version["arch"], R.version["os"]))
    )
})
