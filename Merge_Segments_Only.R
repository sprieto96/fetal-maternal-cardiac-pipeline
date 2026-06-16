# ==============================================================================
#   PHASE 1: EXPLICIT ONE-FOLDER EXCEL (.XLSX) SEGMENT-ONLY MERGE & VERIFICATION
# ==============================================================================

# Ensure the Excel reading library is loaded
if (!requireNamespace("readxl", quietly = TRUE)) install.packages("readxl")
library(readxl)
library(dplyr)
library(stringr)

# Single root directory where your raw .xlsx files live
data_dir   <- "/Users/sergio/522/Merged sleep states"
output_dir <- "/Users/sergio/522/Merged_Outputs_Final_V2_regular"

# Create output folder if it doesn't exist yet
if (!dir.exists(output_dir)) dir.create(output_dir, recursive = TRUE)

# 1. Grab all Excel files (.xlsx) from the 522 folder
all_files <- list.files(path = data_dir, pattern = "\\.xlsx$", full.names = FALSE)

# 2. Isolate Maternal files that have an explicit segment tracker
maternal_files <- all_files[str_detect(all_files, "_MATERNAL_.*from_seg\\d+")]

cat("\n====================================================================\n")
cat("   EXPLICIT PROCESSING LOG: SEGMENTED XLSX MATCHING & MERGING        \n")
cat("====================================================================\n\n")

merge_count <- 0

# 3. Loop through maternal segment files and find their exact fetal .xlsx twin
for (mat_f in maternal_files) {
  
  # Directly swap '_MATERNAL_' for '_FETAL_' to target the matching twin file
  fetal_twin_name <- str_replace(mat_f, "_MATERNAL_", "_FETAL_")
  
  # Check file existence
  if (fetal_twin_name %in% all_files) {
    merge_count <- merge_count + 1
    
    # --- EXECUTE THE MERGE ---
    mat_data <- read_excel(file.path(data_dir, mat_f))
    fet_data <- read_excel(file.path(data_dir, fetal_twin_name))
    
    # Determine the shared alignment column (Segment idx) dynamically
    all_cols <- colnames(mat_data)
    time_col <- all_cols[grep("Segment idx|segment|time|index", all_cols, ignore.case = TRUE)[1]]
    
    if (is.na(time_col) || !(time_col %in% colnames(fet_data))) {
      time_col <- colnames(mat_data)[1] # Fallback
    }
    
    # Perform full outer join on the timing/segment index alignment
    merged_df <- full_join(mat_data, fet_data, by = time_col)
    
    # FIXED: Explicit string replacement to map over to '_FINAL_NEW_from_seg'
    # This handles variations across both your DIAMON and S002 file naming standards
    clean_name <- str_replace(mat_f, "_MATERNAL_(NEW_)?from_seg", "_FINAL_NEW_from_seg")
    out_name   <- str_replace(clean_name, "\\.xlsx$", "_Merged_Processed.csv")
    
    # Save the output as a combined processed CSV
    write.csv(merged_df, file.path(output_dir, out_name), row.names = FALSE)
    
    # 4. EXPLICIT SUCCESS DOCUMENTATION PRINT
    cat(sprintf("[%03d] MERGE SUCCESSFUL:\n", merge_count))
    cat("  ├── MATERNAL SOURCE : ", mat_f, "\n", sep = "")
    cat("  ├── FETAL SOURCE    : ", fetal_twin_name, "\n", sep = "")
    cat("  └── WRITTEN TO DISK : ", out_name, "\n", sep = "")
    cat("--------------------------------------------------------------------\n")
  }
}

if (merge_count == 0) {
  cat("Process complete. No segmented matches found. Check your file naming structures!\n")
} else {
  cat("\n>> Total successfully merged and documented segments:", merge_count, "\n")
}