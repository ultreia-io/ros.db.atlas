# Maintainer guide

Work on `develop`. `main` contains releases.

## Code organization

Each R file groups public functions above the helpers that implement them.

| File                     | Responsibility                                           |
|--------------------------|----------------------------------------------------------|
| `database.R`             | Connection settings, metadata extraction, and comments.  |
| `metadata.R`             | Complete ROS model built from the five CSV files.         |
| `reports.R`              | ROS reports, graph presentation, and relationship links. |
| `ros.db.atlas-package.R` | Package help, shared settings, and load-time setup.      |

## Editable metadata

Keep `models/4.0.0/` in Git. It records the descriptions, keys, and dependencies used by the report and gear graphs.

Use [Guide 01](https://ultreia-io.github.io/ros.db.atlas/articles/guide-01-document-a-database.html) to refresh the CSV files from PostgreSQL. Review the diff before committing the snapshot.

Use [Guide 02](https://ultreia-io.github.io/ros.db.atlas/articles/guide-02-generate-database-documentation.html) to render the snapshot in `output/model/4.0.0/`. This report is separate from the package website.

Keep `ros-db.yaml`, generated reports and SQL exports out of Git.

## Local verification

Run from the package root with development dependencies, Pandoc and LaTeX installed.

```sh
Rscript tools/check.R
```

This generates documentation, runs tests, checks the archive with `--as-cran` and builds the website.

Local and CI checks share the CRAN mirror settings in `tools/check.Renviron`.

**R-CMD-check (Linux R-release)** checks pushes to `develop` and `feature/**` and reports coverage from `develop` to Codecov.

Run **R-CMD-check (All platforms)** to check the same Linux-built archive on Linux R-devel, macOS, and Windows.

Archives and check output stay in `build/`.

See [CI workflows](https://github.com/ultreia-io/ros.db.atlas/blob/develop/.github/CI.md) for triggers, artifacts and the release sequence.

## Website

Website builds use `pkgdown` and `zip`, declared in `Config/Needs/website`.

Run this command from the package root to build the website by itself.

```sh
Rscript tools/build-site.R
```

## GitHub release

1. Set the release version in `DESCRIPTION` and finalize the matching `NEWS.md` heading.
2. Run the local checks, then commit and push the release changes on `develop`.
3. Run **Actions → Release - Start** on `develop` to open a release pull request.
4. Wait for its checks to pass, then merge the pull request into `main`.

**Release - Finish** verifies the merged files, publishes the checked archive and checksum, reports coverage, and deploys the website.

## License

GPL-3. See [LICENSE](LICENSE).
