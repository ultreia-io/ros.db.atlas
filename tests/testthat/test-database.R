test_that("ROS connections delegate YAML prompts and set the PostgreSQL transaction policy", {
  connection <- new.env()
  statements <- character()
  local_mocked_bindings(
    db_connect_from_yaml = function(drv, config_file, prompt = FALSE) {
      expect_s4_class(drv, "PqDriver")
      expect_identical(config_file, "database.yaml")
      expect_true(prompt)
      connection
    },
    .package = "db.tools"
  )
  local_mocked_bindings(
    dbExecute = function(conn, statement) {
      expect_identical(conn, connection)
      statements <<- c(statements, statement)
      0L
    },
    .package = "DBI"
  )

  expect_identical(connect_to_ros("database.yaml"), connection)
  expect_identical(connect_to_ros("database.yaml", read_only = FALSE), connection)
  expect_identical(statements,
    c("SET default_transaction_read_only = on", "SET default_transaction_read_only = off"))
})

test_that("a failed transaction policy closes the ROS connection", {
  connection <- new.env()
  disconnected <- NULL
  local_mocked_bindings(
    db_connect_from_yaml = function(...) connection,
    .package = "db.tools"
  )
  local_mocked_bindings(
    dbExecute = function(...) stop("Cannot set transaction policy"),
    dbDisconnect = function(conn) {
      disconnected <<- conn
      TRUE
    },
    .package = "DBI"
  )

  expect_error(connect_to_ros(), "Cannot set transaction policy")
  expect_identical(disconnected, connection)
  expect_error(connect_to_ros(read_only = NA), "read_only must be TRUE or FALSE")
})

test_that("metadata extraction uses a read-only connection and saves a reusable snapshot", {
  withr::local_dir(withr::local_tempdir())
  metadata <- fixture_ros_metadata()
  connection <- new.env()
  local_mocked_bindings(
    connect_to_ros = function(config_file, read_only = TRUE) {
      expect_identical(config_file, "custom.yaml")
      expect_true(read_only)
      connection
    }
  )
  local_mocked_bindings(
    extract_schema_metadata = function(schemas, connection_provider) {
      expect_setequal(schemas, c(ROS_SCHEMAS$ALL, ROS_SCHEMAS$CODE_LIST))
      expect_identical(connection_provider(), connection)
      metadata
    },
    .package = "db.atlas"
  )

  destination <- file.path("custom metadata", "snapshot")
  expect_identical(ros_extract_metadata("custom.yaml", output_directory = destination), metadata)
  expect_setequal(list.files(destination), paste0(names(metadata), ".csv"))
  expect_false(dir.exists(DB_METADATA_DIRECTORY))

  expect_identical(ros_extract_metadata("custom.yaml"), metadata)
  expect_setequal(list.files(DB_METADATA_DIRECTORY),
    paste0(names(metadata), ".csv"))
  saved <- db.atlas::read_metadata(DB_METADATA_DIRECTORY)
  expect_equal(as.data.frame(saved$tables_description), metadata$tables_description)
})

test_that("comment previews are read-only and applying comments permits writes", {
  read_only_modes <- logical()
  apply_modes <- logical()
  connection <- new.env()
  statements <- "COMMENT ON TABLE ros_meta.observer IS 'Observer records';"
  local_mocked_bindings(
    connect_to_ros = function(config_file, read_only = TRUE) {
      expect_identical(config_file, "custom.yaml")
      read_only_modes <<- c(read_only_modes, read_only)
      connection
    }
  )
  local_mocked_bindings(
    apply_metadata_comments = function(metadata, connection_provider, apply) {
      expect_identical(metadata, "example-metadata")
      expect_identical(connection_provider(), connection)
      apply_modes <<- c(apply_modes, apply)
      statements
    },
    .package = "db.atlas"
  )

  expect_identical(ros_apply_comments(config_file = "custom.yaml", input_directory = "example-metadata"),
    statements)
  expect_identical(ros_apply_comments(apply = TRUE, config_file = "custom.yaml", input_directory = "example-metadata"),
    statements)
  expect_error(ros_apply_comments(apply = NA), "apply must be TRUE or FALSE")
  expect_identical(read_only_modes, c(TRUE, FALSE))
  expect_identical(apply_modes, c(FALSE, TRUE))
})

test_that("comment SQL is saved to a dated file and replaced on a repeated export", {
  withr::local_dir(withr::local_tempdir())
  statements <- c("COMMENT ON SCHEMA ros_meta IS 'Metadata';",
    "COMMENT ON TABLE ros_meta.observer IS 'Observer records';")

  output <- ros_save_comments_sql(statements, date = "2026-01-02")
  expect_identical(output, file.path("output", "sql", "ros-comments-4.0.0-2026-01-02.sql"))
  expect_identical(readLines(output), statements)
  expect_identical(ros_save_comments_sql(statements[[2L]], date = "2026-01-02"), output)
  expect_identical(readLines(output), statements[[2L]])
})

test_that("extraction reports a missing PostgreSQL driver before connecting", {
  extract <- ros_extract_metadata
  environment(extract) <- list2env(list(
    requireNamespace = function(package, quietly) {
      expect_identical(package, "RPostgres")
      FALSE
    }
  ), parent = environment(extract))
  expect_error(extract(), "Install RPostgres to extract metadata", fixed = TRUE)
})
