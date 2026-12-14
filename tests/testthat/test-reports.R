test_that("the complete ROS report links only the requested graphs", {
  skip_if_not_installed("rmarkdown")
  skip_if_not(rmarkdown::pandoc_available(), "Pandoc is required to render reports")
  withr::local_dir(withr::local_tempdir())

  gear_schemas <- c("ros_ll", "ros_ps", "ros_pl", "ros_gn")
  shared_schemas <- c("ros_meta", "ros_common")
  schemas <- c(shared_schemas, gear_schemas, "refs_admin")
  tables <- c("observer", "observation_dataset", rep("fishing_event", length(gear_schemas)), "countries")
  table_metadata <- data.frame(schema = schemas, table = tables, description = NA_character_)
  foreign_keys <- data.frame(
    schema = c("ros_meta", "ros_common", gear_schemas),
    table = c("observer", "observation_dataset", rep("fishing_event", length(gear_schemas))),
    foreign_key = c("observer_country", "dataset_observer", paste0(gear_schemas, "_dataset")),
    target_schema = c("refs_admin", "ros_meta", rep("ros_common", length(gear_schemas))),
    target_table = c("countries", "observer", rep("observation_dataset", length(gear_schemas)))
  )
  foreign_keys$columns <- as.list(c("country_id", "observer_id", rep("dataset_id", length(gear_schemas))))
  foreign_keys$target_columns <- rep(list("id"), nrow(foreign_keys))
  metadata <- list(
    schemas_description = data.frame(schema = schemas, description = NA_character_),
    tables_description = table_metadata,
    tables_columns = data.frame(
      schema = c(schemas, foreign_keys$schema), table = c(tables, foreign_keys$table),
      column = c(rep("id", length(schemas)), unlist(foreign_keys$columns)),
      type = "integer", mandatory = "YES", description = NA_character_
    ),
    tables_foreign_keys = foreign_keys,
    tables_primary_keys = data.frame(schema = schemas, table = tables,
      primary_key_columns = I(rep(list("id"), length(schemas))))
  )
  metadata$tables_description <- rbind(table_metadata,
    data.frame(schema = "refs_admin", table = "unused_codes", description = NA_character_))
  db.atlas::write_metadata(metadata, file.path("models", "4.0.0"))

  report <- ros_generate_documentation()[[1L]]
  expect_identical(report, normalizePath(file.path(DB_REPORT_DIRECTORY, "index.html"), winslash = "/"))
  page <- xml2::read_html(report)
  page_ids <- xml2::xml_attr(xml2::xml_find_all(page, "//*[@id]"), "id")
  expect_true(all(paste0("schema_", schemas) %in% page_ids))
  expect_false(paste0("table_", db.atlas::atlas_anchor("refs_admin", "unused_codes")) %in% page_ids)
  expect_true(all(paste0("table_", db.atlas::atlas_anchor(schemas, tables)) %in% page_ids))
  expect_setequal(list.files(dirname(report), pattern = "[.]html$"),
    c("index.html", sprintf("ROS_database_dependencies_%s.html", gear_schemas)))

  graph_nodes <- function(page, schema) {
    filename <- sprintf("ROS_database_dependencies_%s.html", schema)
    link <- sprintf("//*[@id='schema_%s']//*[@id='graph_%s']/p/a[@href='%s']", schema, schema, filename)
    expect_length(xml2::xml_find_all(page, link), 1L)
    graph <- xml2::read_html(file.path(dirname(report), filename))
    payload <- xml2::xml_find_first(graph, "//script[@type='application/json'][@data-for]")
    jsonlite::fromJSON(xml2::xml_text(payload))$x
  }

  for (schema in gear_schemas) {
    graph <- graph_nodes(page, schema)
    expect_setequal(graph$nodes$id,
      c("ros_meta.observer", "ros_common.observation_dataset", paste0(schema, ".fishing_event")))
    expect_true(all(c(graph$edges$from, graph$edges$to) %in% graph$nodes$id))
    expect_true(any(graph$edges$from == paste0(schema, ".fishing_event") &
      graph$edges$to == "ros_common.observation_dataset"))
  }

  default_report <- report
  input <- "custom metadata"
  output <- file.path("custom reports", "atlas")
  expect_true(file.rename(DB_METADATA_DIRECTORY, input))
  report <- ros_generate_documentation(
    date = "2026-01-02",
    graph_schemas = "ros_meta",
    input_directory = input,
    output_directory = output
  )[[1L]]
  expect_identical(report, normalizePath(file.path(output, "index.html"), winslash = "/"))
  expect_true(dir.exists(file.path(output, "graph-assets")))
  page <- xml2::read_html(report)
  graph_sections <- xml2::xml_find_all(page, "//h3[normalize-space(.)='Dependency graph']/parent::*")
  expect_identical(xml2::xml_attr(graph_sections, "id"), "graph_ros_meta")
  expect_setequal(list.files(dirname(report), pattern = "[.]html$"),
    c("index.html", "ROS_database_dependencies_ros_meta.html"))
  expect_identical(graph_nodes(page, "ros_meta")$nodes$id, "ros_meta.observer")

  report <- ros_generate_documentation(
    graph_schemas = character(),
    input_directory = input,
    output_directory = output
  )[[1L]]
  expect_setequal(list.files(dirname(default_report), pattern = "[.]html$"),
    c("index.html", sprintf("ROS_database_dependencies_%s.html", gear_schemas)))
  expect_identical(list.files(dirname(report), pattern = "[.]html$"), "index.html")
  page <- xml2::read_html(report)
  expect_length(xml2::xml_find_all(page, "//h3[normalize-space(.)='Dependency graph']"), 0L)
  page_ids <- xml2::xml_attr(xml2::xml_find_all(page, "//*[@id]"), "id")
  expect_true(all(paste0("schema_", schemas) %in% page_ids))
})

test_that("invalid report settings fail before reading the snapshot", {
  withr::local_dir(withr::local_tempdir())
  for (date in list("14/12/2026", NA_character_, c("2026-01-01", "2026-01-02"))) {
    expect_error(ros_generate_documentation(date = date), "YYYY-MM-DD")
  }
  for (schemas in list(1L, "", c("ros_ps", NA_character_))) {
    expect_error(ros_generate_documentation(graph_schemas = schemas), "graph_schemas")
  }
  expect_false(dir.exists(DB_REPORT_DIRECTORY))
})

test_that("unknown graph schemas are reported together before writing files", {
  withr::local_dir(withr::local_tempdir())
  db.atlas::write_metadata(fixture_ros_metadata(), DB_METADATA_DIRECTORY)
  expect_error(
    ros_generate_documentation(graph_schemas = c("ros_ll", "ros_missing", "refs_missing")),
    "Unknown graph schemas: ros_missing, refs_missing"
  )
  expect_false(dir.exists(DB_REPORT_DIRECTORY))
})

test_that("report links distinguish official code lists from local tables", {
  expect_identical(ros_link_to_type("refs_fishery.hook_types"), "Code list")
  expect_identical(ros_link_to_type("ros_meta.observer"), "ROS registry")
  expect_identical(ros_link_to_type("ros_ll.fishing_event"), "ROS data")
  expect_identical(ros_link_to_type(""), "Database table")

  hook_link <- ros_link_to_url("refs_fishery", "hook_types", "refs_fishery.hook_types")
  expect_match(hook_link, "https://data.iotc.org/reference/latest/domain/fisheries/#hookAndTerminalDevices",
    fixed = TRUE)
  expect_match(hook_link, ">refs_fishery.hook_types</a>", fixed = TRUE)

  local_link <- ros_link_to_url("refs_admin", "custom_codes", "refs_admin.custom_codes")
  anchor <- db.atlas::atlas_anchor("refs_admin", "custom_codes")
  expect_identical(local_link, sprintf("<a href='#table_%s'>refs_admin.custom_codes</a>", anchor))
})
