#' Build the ROS model with directly referenced code lists
#'
#' Keep every table in a `ros_*` schema. Include a `refs_*` table only when
#' a foreign key on a ROS table points directly to it. References between
#' code lists do not bring additional tables into the model.
#'
#' The selection runs in memory and leaves the five CSV files saved by
#' [ros_extract_metadata()] unchanged.
#'
#' @param version ROS model version. Only `4.0.0` is supported.
#' @param input_directory Directory containing the five metadata CSV files.
#'   Defaults to [DB_METADATA_DIRECTORY].
#' @return A `dbschema_model` with the ROS version in its `version` attribute.
#' @export
ros_db_metadata_create <- function(version = IOTC_ROS,
                                   input_directory = DB_METADATA_DIRECTORY) {
  if (!identical(version, IOTC_ROS)) stop("This project supports only ROS 4.0.0.")
  metadata <- db.atlas::read_metadata(input_directory)
  keys <- metadata$tables_foreign_keys
  direct <- startsWith(keys$schema, "ros_") & startsWith(keys$target_schema, "refs_")
  code_lists <- unique(paste(keys$target_schema[direct], keys$target_table[direct], sep = "."))

  tables <- metadata$tables_description
  ids <- paste(tables$schema, tables$table, sep = ".")
  keep <- startsWith(tables$schema, "ros_") | ids %in% code_lists
  selected <- ids[keep]

  metadata$tables_description <- tables[keep]
  metadata$schemas_description <- metadata$schemas_description[
    metadata$schemas_description$schema %in% tables$schema[keep]
  ]
  for (name in c("tables_columns", "tables_primary_keys")) {
    rows <- metadata[[name]]
    metadata[[name]] <- rows[paste(rows$schema, rows$table, sep = ".") %in% selected]
  }
  # Only retain relationships whose two endpoints are in the report.
  metadata$tables_foreign_keys <- keys[
    paste(keys$schema, keys$table, sep = ".") %in% selected &
      paste(keys$target_schema, keys$target_table, sep = ".") %in% selected
  ]
  model <- db.atlas::build_schema_model(metadata)
  attr(model, "version") <- version
  model
}
