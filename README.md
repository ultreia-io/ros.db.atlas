# ros.db.atlas

[![Build](https://img.shields.io/github/actions/workflow/status/ultreia-io/ros.db.atlas/R-CMD-check-linux-release.yaml?branch=develop&label=Build&logo=githubactions&logoColor=white)](https://github.com/ultreia-io/ros.db.atlas/actions/workflows/R-CMD-check-linux-release.yaml?query=branch%3Adevelop)
[![Website](https://img.shields.io/badge/website-documentation-blue?logo=readthedocs&logoColor=white)](https://ultreia-io.github.io/ros.db.atlas/index.html)
[![License](https://img.shields.io/badge/license-GPL--3-blue?logo=gnu&logoColor=white)](https://github.com/ultreia-io/ros.db.atlas/blob/main/LICENSE)

[![Latest release](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fapi.github.com%2Frepos%2Fultreia-io%2Fros.db.atlas%2Freleases%2Flatest&query=%24.tag_name&label=Latest%20release&color=blue&logo=github&logoColor=white)](https://github.com/ultreia-io/ros.db.atlas/releases/latest)
![CRAN release](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fcrandb.r-pkg.org%2Fros.db.atlas&query=%24.Version&label=CRAN%20release&color=brightgreen&logo=r&logoColor=white)

[![Coverage develop](https://img.shields.io/codecov/c/github/ultreia-io/ros.db.atlas/develop?label=coverage%20develop&logo=codecov)](https://app.codecov.io/gh/ultreia-io/ros.db.atlas/tree/develop)
[![Coverage main](https://img.shields.io/codecov/c/github/ultreia-io/ros.db.atlas/main?label=coverage%20main&logo=codecov)](https://app.codecov.io/gh/ultreia-io/ros.db.atlas/tree/main)

## About this project

> `ros.db.atlas` provides tools to document the PostgreSQL database of the IOTC Regional Observer Scheme (ROS).

The package supports two complementary tasks.

- Maintain the descriptions of database schemas, tables and columns.
- Generate offline HTML documentation with interactive dependency graphs for each fishing gear.

Read the [Terminology][terminology] for the concepts used throughout this documentation.

## Features

**Metadata and database descriptions**

By default, the five metadata CSV files are stored in `models/<ros-version>/`. The currently supported ROS database version is `4.0.0`.

- Extract PostgreSQL descriptions, columns, and keys to CSV.
- Edit descriptions and preview the SQL changes before applying them.
- Save the generated SQL for reuse on another ROS database.

**Reports and dependencies**

By default, the HTML report and dependency graphs are stored in `output/model/<ros-version>/`.

- Generate one HTML page covering every ROS table and the code lists its foreign keys reference directly.
- Link reference tables to their IOTC code lists where a URL is configured.
- Open the selected schema graphs from the complete report’s table of contents.

## Installation

To install from GitHub, use `pak`. Install it first if you don’t already have it.

```r
install.packages("pak")
```

To install the latest release from GitHub, use this command.

```r
pak::pak("ultreia-io/ros.db.atlas@*release")
```

To try the development version, use the `develop` branch.

```r
pak::pak("ultreia-io/ros.db.atlas@develop")
```

[terminology]: https://ultreia-io.github.io/ros.db.atlas/terminology.html

## Documentation

### Docs

- [Terminology](https://ultreia-io.github.io/ros.db.atlas/terminology.html) — the database and report concepts used by the ROS atlas.
- [Package resources](https://ultreia-io.github.io/ros.db.atlas/articles/resources.html) — download configuration files and report templates.

### Guides

- [Guide 01 - Document the ROS database](https://ultreia-io.github.io/ros.db.atlas/articles/guide-01-document-a-database.html) — extract PostgreSQL metadata, edit the CSV files and apply the reviewed comments.
- [Guide 02 - Generate ROS database documentation](https://ultreia-io.github.io/ros.db.atlas/articles/guide-02-generate-database-documentation.html) — build one HTML report and choose the gear graphs to include.

### R API

- [R API reference](https://ultreia-io.github.io/ros.db.atlas/reference/index.html) — metadata, database and report functions.

### For developers

- [Contributing](https://ultreia-io.github.io/ros.db.atlas/CONTRIBUTING.html) — prepare and submit a change.
- [Maintainer guide](https://ultreia-io.github.io/ros.db.atlas/DEVELOPMENT.html) — run local checks and prepare a release.
- [CI workflows](https://ultreia-io.github.io/ros.db.atlas/CI.html) — follow the platform checks, site deployment and release workflows.

## Related packages

- [db.tools](https://github.com/ultreia-io/db.tools) provides database connection and SQL helpers.
- [db.atlas](https://github.com/ultreia-io/db.atlas) builds the models, reports, and graphs.
