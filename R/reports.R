#' Generate the complete ROS 4.0.0 documentation site
#'
#' Render all ROS tables and their directly referenced code lists in
#' `index.html` inside `output_directory`. [ros_db_metadata_create()] selects the
#' tables. Choosing graphs does not change the tables in the report.
#' The date labels the report.
#' R Markdown, Pandoc and htmlwidgets dependencies must be available.
#'
#' @param date Character scalar in YYYY-MM-DD format. Defaults to DEFAULT_TIME_STAMP,
#' which is set to the current date when the package is loaded.
#' @param graph_schemas Character vector of schemas to graph. Defaults to the four
#'   fishing gear schemas. Gear graphs also show related tables from `ros_meta`
#'   and `ros_common`. Use `character()` to generate the report by itself.
#' @param input_directory Directory containing the five metadata CSV files.
#'   Defaults to [DB_METADATA_DIRECTORY].
#' @param output_directory Directory for the HTML report, graphs and supporting
#'   files. Defaults to [DB_REPORT_DIRECTORY] and is created if needed.
#' @return A list containing the generated model page path, invisibly.
#' @export
ros_generate_documentation <- function(
    date = DEFAULT_TIME_STAMP,
    graph_schemas = setdiff(ROS_SCHEMAS$ALL, c("ros_meta", "ros_common")),
    input_directory = DB_METADATA_DIRECTORY,
    output_directory = DB_REPORT_DIRECTORY) {
  if (length(date) != 1L || is.na(date) ||
      !grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", date) || is.na(as.Date(date))) {
    stop("The report date must use YYYY-MM-DD.")
  }
  if (!is.character(graph_schemas) || anyNA(graph_schemas) || any(!nzchar(graph_schemas))) {
    stop("`graph_schemas` must be a character vector of schema names.", call. = FALSE)
  }
  model <- ros_db_metadata_create(input_directory = input_directory)
  unknown_schemas <- setdiff(graph_schemas, db.atlas::model_schemas(model)$schema)
  if (length(unknown_schemas)) {
    stop("Unknown graph schemas: ", paste(unknown_schemas, collapse = ", "), call. = FALSE)
  }
  report <- ros_render_report(model, date, unique(graph_schemas), output_directory)
  invisible(list(report))
}

ros_render_report <- function(model, date, graph_schemas, output_directory) {
  schemas <- db.atlas::model_schemas(model)$schema
  graph_files <- setNames(sprintf("ROS_database_dependencies_%s.html", schemas), schemas)
  selected_graphs <- graph_files[graph_schemas]
  config <- ros_report_config(date, selected_graphs, output_directory)
  dir.create(config$output_directory, recursive = TRUE, showWarnings = FALSE)
  shared_schemas <- c("ros_meta", "ros_common")
  gear_schemas <- setdiff(ROS_SCHEMAS$ALL, shared_schemas)
  for (schema_name in graph_schemas) {
    graph_config <- config
    included_schemas <- schema_name
    graph_label <- schema_name
    if (schema_name %in% gear_schemas) {
      included_schemas <- c(shared_schemas, schema_name)
      graph_config$graph_entry_point <- "ros_common.observation_dataset.id"
      graph_config$graph_standalone_tables <- paste0("ros_meta.", c(
        "observer", "observer_accreditation", "observer_identifier_mapping",
        "contact", "focal_point", "vessel", "vessel_licensed_target_species"
      ))
      graph_config$schema_colors <- setNames(c("lightgray", "lightblue", "orange"), included_schemas)
      graph_label <- paste("Gear", toupper(sub("^ros_", "", schema_name)))
    }
    graph_config$title <- sprintf(
      "IOTC ROS Database dependency graph (version: %s %s) - %s",
      IOTC_ROS, date, graph_label
    )
    graph_file <- file.path(config$output_directory, graph_files[[schema_name]])
    htmlwidgets::saveWidget(
      db.atlas::dependency_graph(model, graph_config, schemas = included_schemas),
      graph_file,
      title = graph_config$title,
      selfcontained = FALSE,
      libdir = "graph-assets"
    )
  }
  report <- db.atlas::render_schema_report(model, config, timestamp = Sys.time())
  stale_graphs <- setdiff(graph_files, selected_graphs)
  if (length(stale_graphs)) unlink(file.path(config$output_directory, stale_graphs))
  invisible(report)
}

ros_report_config <- function(date, graph_files, output_directory) {
  db.atlas::atlas_report_config(
    title = sprintf("IOTC ROS Database (version: %s %s)", IOTC_ROS, date),
    abstract = "This document describes the ROS database tables.",
    author = "IOTC Secretariat <IOTC-Secretariat@fao.org>",
    logo = system.file("templates", "IOTC_with_text.png",
                          package = "ros.db.atlas", mustWork = TRUE),
    schema_groups = list(ROS = ROS_SCHEMAS$ALL, `Reference data` = ROS_SCHEMAS$CODE_LIST),
    schema_colors = ros_report_colors,
    schema_graph_links = graph_files,
    filename_prefix = "index",
    output_directory = output_directory,
    link_type = ros_link_to_type,
    link_url = ros_link_to_url,
    domain_labels = c(ros_meta = "ROS metadata", ros_common = "ROS common"),
    timestamp_format = "",
    sections = c(columns = TRUE, dependencies = TRUE, usages = TRUE, graphs = FALSE),
    template_overrides = list(
      report = system.file("templates", "atlas-report.Rmd.tpl",
                          package = "ros.db.atlas", mustWork = TRUE),
      style = system.file("templates", "atlas-report.css",
                          package = "ros.db.atlas", mustWork = TRUE)
    )
  )
}

#' Classify one relationship target for display
#'
#' Return the label used in report dependency and usage tables.
#'
#' @param schema_and_table One qualified schema.table identifier.
#' @return One of Code list, ROS registry, ROS data or Database table.
#' @export
ros_link_to_type <- function(schema_and_table) {
  if (is_column_code_list_function(schema_and_table)) return("Code list")
  if (is_column_registry_function(schema_and_table)) return("ROS registry")
  if (is_column_data_function(schema_and_table)) return("ROS data")
  "Database table"
}

#' Build a report link for one relationship target
#'
#' Use the configured official code-list URL when available, otherwise a local table anchor.
#'
#' Code-list mappings are loaded from the packaged config/ros-code-list-urls.csv.
#' Internal links use stable anchors provided by db.atlas.
#'
#' @param schema Character scalar naming the target schema.
#' @param table Character scalar naming the target table.
#' @param schema_and_table Qualified schema.table identifier used as link text and mapping key.
#' @return An HTML anchor string.
#' @export
ros_link_to_url <- function(schema, table, schema_and_table) {
  if (is_column_code_list_function(schema_and_table)) {
    url <- ROS_CODE_LIST_URLS[codelist == schema_and_table, codelist_url]
    if (length(url)) return(sprintf("<a target='_iotc_code_lists' href='%s'>%s</a>", url[[1L]], schema_and_table))
  }
  sprintf("<a href='#table_%s'>%s</a>", db.atlas::atlas_anchor(schema, table), schema_and_table)
}

#' Schema colours used in model reports
#'
#' Assigns a colour to each ROS and reference schema. Changes affect subsequent report renders.
#' @format Named character vector of hexadecimal colour codes, indexed by schema name.
#' @examples
#' ros_report_colors["ros_ll"]
#' @export
ros_report_colors <- c(
  ros_meta = "#D1D5DB", ros_common = "#93C5FD", ros_ps = "#FDBA74",
  ros_ll = "#86EFAC", ros_pl = "#C4B5FD", ros_gn = "#F9A8D4",
  refs_admin = "#FDE68A", refs_biology = "#FDE68A", refs_data = "#FDE68A",
  refs_fishery = "#FDE68A", refs_fishery_config = "#FDE68A",
  refs_gis = "#FDE68A", refs_meta = "#FDE68A"
)

# Internal helpers

#' Identify reference-data table identifiers
#'
#' Internal vectorised classification helper.
#'
#' @param value Character vector of qualified schema.table identifiers.
#' @return A logical vector identifying values matching the refs_ schema convention.
#' @keywords internal
is_column_code_list_function <- function(value) str_length(value) > 0 & value %like% "refs_.+"

#' Identify ROS registry table identifiers
#'
#' Internal vectorised classification helper.
#'
#' @param value Character vector of qualified schema.table identifiers.
#' @return A logical vector identifying values matching the ros_meta schema convention.
#' @keywords internal
is_column_registry_function <- function(value) str_length(value) > 0 & value %like% "ros_meta.+"

#' Identify non-reference, non-registry table identifiers
#'
#' Internal vectorised classification helper.
#'
#' @param value Character vector of qualified schema.table identifiers.
#' @return A logical vector identifying other nonempty table identifiers.
#' @keywords internal
is_column_data_function <- function(value) str_length(value) > 0 & !value %like% "refs_.+|ros_meta.+"
