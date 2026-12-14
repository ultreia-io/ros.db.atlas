#' Open a PostgreSQL connection with an explicit transaction policy
#'
#' [db.tools::db_connect_from_yaml()] opens the connection and resolves YAML
#' `!env` entries. If a referenced variable is unset or empty, db.tools prompts
#' for its value and reuses the answer for the rest of the R session.
#' The connection is closed if setting the transaction policy fails.
#'
#' @param config_file YAML connection file; defaults to ros-db.yaml.
#' @param read_only Logical scalar; TRUE by default. FALSE explicitly permits database writes.
#' @return An open DBI connection. The caller owns it and must disconnect it.
#' @export
connect_to_ros <- function(config_file = "ros-db.yaml", read_only = TRUE) {
  if (!is.logical(read_only) || length(read_only) != 1L || is.na(read_only)) {
    stop("read_only must be TRUE or FALSE.")
  }
  connection <- db.tools::db_connect_from_yaml(
    drv = RPostgres::Postgres(),
    config_file = config_file,
    prompt = TRUE
  )
  tryCatch({
    DBI::dbExecute(connection, paste("SET default_transaction_read_only =", if (read_only) "on" else "off"))
    connection
  }, error = function(error) {
    DBI::dbDisconnect(connection)
    stop(error)
  })
}

#' Extract the ROS 4.0.0 database metadata
#'
#' Read PostgreSQL catalog metadata for the configured ROS and reference schemas.
#'
#' Uses a managed read-only connection and never modifies database data or comments.
#' Writes or replaces the five metadata CSV files in `output_directory`.
#' Apply edited CSV descriptions before re-extracting, because extraction overwrites them.
#'
#' @param config_file YAML connection file; defaults to ros-db.yaml.
#' @param output_directory Directory in which to write the five CSV files.
#'   Defaults to [DB_METADATA_DIRECTORY]. The directory is created if needed.
#' @return The five-component extracted metadata list invisibly.
#' @export
ros_extract_metadata <- function(config_file = "ros-db.yaml",
                                 output_directory = DB_METADATA_DIRECTORY) {
  if (!requireNamespace("RPostgres", quietly = TRUE)) stop("Install RPostgres to extract metadata.")
  metadata <- db.atlas::extract_schema_metadata(
    unique(c(ROS_SCHEMAS$ALL, ROS_SCHEMAS$CODE_LIST)),
    function() connect_to_ros(config_file)
  )
  db.atlas::write_metadata(metadata, output_directory)
  invisible(metadata)
}

#' Preview or apply descriptions from the saved metadata
#'
#' Generate schema, table and column COMMENT statements using db.atlas.
#'
#' Only nonempty description values are applied; NA and blank values are skipped.
#' Applying comments requires ownership or equivalent database privileges.
#' The temporary connection is closed by db.tools; local CSV files are not changed.
#'
#' @param apply Logical scalar. FALSE returns SQL using a read-only connection;
#' TRUE executes all generated statements in one transaction using a writable connection.
#' @param config_file YAML connection file; defaults to ros-db.yaml.
#' @param input_directory Directory containing the five metadata CSV files.
#'   Defaults to [DB_METADATA_DIRECTORY].
#' @return A character vector of generated SQL statements, also returned when applied.
#' @export
ros_apply_comments <- function(apply = FALSE, config_file = "ros-db.yaml",
                               input_directory = DB_METADATA_DIRECTORY) {
  if (!is.logical(apply) || length(apply) != 1L || is.na(apply)) stop("apply must be TRUE or FALSE.")
  db.atlas::apply_metadata_comments(
    input_directory,
    function() connect_to_ros(config_file, read_only = !apply),
    apply = apply
  )
}

#' Save database comment SQL for reuse
#'
#' Write the SQL returned by ros_apply_comments() beneath output/sql.
#' The filename includes the model version and shared report date.
#' Creates the directory when needed; saving again for the same date replaces the file.
#'
#' @param comments_sql Character vector of SQL statements returned by ros_apply_comments().
#' @param date Report date used in the filename; defaults to DEFAULT_TIME_STAMP.
#' @return The saved SQL file path invisibly. No database connection is opened.
#' @examples
#' \dontrun{
#' comments_sql <- ros_apply_comments()
#' ros_save_comments_sql(comments_sql)
#' }
#' @export
ros_save_comments_sql <- function(comments_sql, date = DEFAULT_TIME_STAMP) {
  dir.create(DB_SQL_DIRECTORY, recursive = TRUE, showWarnings = FALSE)
  path <- file.path(DB_SQL_DIRECTORY, sprintf("ros-comments-%s-%s.sql", IOTC_ROS, date))
  writeLines(comments_sql, path)
  invisible(path)
}
