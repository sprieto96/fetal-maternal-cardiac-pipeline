# ==============================================================================
#   PHASE 2: FINAL PROCESSING (Updated for 1-Row = 1-Minute Data)
# ==============================================================================

library(dplyr)
library(stringr)
library(zoo)

# Directory paths
data_dir   <- "/Users/sergio/522/Merged_Outputs"
output_dir <- "/Users/sergio/522/Final_Merged_Segments"

if (!dir.exists(output_dir)) dir.create(output_dir, recursive = TRUE)

all_files <- list.files(path = data_dir, pattern = "\\.csv$", full.names = FALSE)

cat("\n====================================================================\n")
cat("   PHASE 2: 30-MIN TRIMMING (30 ROWS) & 5-MIN MA (5 ROWS)           \n")
cat("====================================================================\n\n")

processed_count <- 0

# --- ANALYSIS PARAMETERS (Updated for 1 row = 1 minute) ---
WINDOW_SIZE       <- 5   # 5 rows = 5 minutes
TRIM_SIZE         <- 30  # 30 rows = 30 minutes
RR_DROP_THRESHOLD <- 0.60

for (f in all_files) {
  
  df <- read.csv(file.path(data_dir, f))
  
  # --- Step 1: Strict 30-Minute Trimming (30 Rows) ---
  if (nrow(df) > (TRIM_SIZE * 2)) {
    df <- df %>% dplyr::slice((TRIM_SIZE + 1):(n() - TRIM_SIZE))
  } else {
    cat(sprintf("[-] SKIPPED (FILE TOO SHORT TO TRIM 30 MINS): %s\n", f))
    next
  }
  
  # --- Step 2: Calculate 5-Minute Moving Averages (5 Rows) ---
  metrics_to_roll <- colnames(df)[grep("fhr|mhr|fsd|msd|frmssd|mrmssd", colnames(df), ignore.case = TRUE)]
  
  if (nrow(df) >= WINDOW_SIZE && length(metrics_to_roll) > 0) {
    for (col in metrics_to_roll) {
      new_col_name <- paste0(col, "_05")
      df[[new_col_name]] <- zoo::rollmean(df[[col]], k = WINDOW_SIZE, fill = NA, align = "center")
    }
  }
  
  # --- Step 3: RR_Drop Quality Filtering ---
  if ("fRRdrop" %in% colnames(df) && "mRRdrop" %in% colnames(df)) {
    df <- df %>% dplyr::filter(fRRdrop > RR_DROP_THRESHOLD & mRRdrop > RR_DROP_THRESHOLD)
  } else if ("fRRdrop" %in% colnames(df)) {
    df <- df %>% dplyr::filter(fRRdrop > RR_DROP_THRESHOLD)
  }
  
  # Final save
  if (nrow(df) > 0) {
    processed_count <- processed_count + 1
    write.csv(df, file.path(output_dir, f), row.names = FALSE)
    cat(sprintf("[%03d] PROCESSED: %s\n", processed_count, f))
  } else {
    cat(sprintf("[-] SKIPPED (FAILED QUALITY AFTER TRIM): %s\n", f))
  }
}

cat(sprintf("\n>> Final Processing Complete. Saved %d files to 'Final_Merged_Segments'.\n", processed_count))