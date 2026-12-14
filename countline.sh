#!/bin/bash

# Default values
total_lines=0
total_files=0
extensions=()
flat_paths=()
recursive_paths=()
files=()
total_only=false

# help message
print_help() {
    cat << EOF
Usage: ./count_lines.sh [OPTIONS]

Options:
  -t, --type EXT         Filter by file extension(s) (e.g., -t .c .h)
  -p, --path DIR         Specify one or more directories/files to search (non-recursively)
  -pr, --path-recursive  Specify one or more directories to search recursively
  -tot, --total-only     Show only total line count (no file details)
  -h, --help             Show this help message and exit

You can also specify files as the first consecutive arguments; they will be added to the files to count if they match the extension filter.
If no path is provided, will default to "."

Examples:
  ./count_lines.sh --type .c .h --path ./includes --path-recursive ./src
      Count lines in .c and .h files inside ./includes and inside ./src all of its directories recursively

  ./count_lines.sh Makefile file1.txt
      Count lines in the specific files (e.g., Makefile and file1.txt)

  ./count_lines.sh --total-only -pr ./src
      Show only the total line count in ./src/ recursively

  ./count_lines.sh Makefile ../homework.docs dir1/file1.txt -p ./src -t .txt .c -tot
      Will count lines in file1.txt and in .c and .txt files inside ./src, ignoring Makefile and homework.docx
EOF
}

# counts lines in a single file
count_lines() {
    local file="$1"
    local lines
    lines=$(wc -l < "$file")
    if [ "$total_only" != true ]; then
        printf "%4d %s\n" "$lines" "$file"
    fi
    total_lines=$((total_lines + lines))
    total_files=$((total_files + 1))
}

# Checks if file matches any of the specified extensions
matches_extension() {
    local file="$1"
    if [ ${#extensions[@]} -eq 0 ]; then
        return 0
    fi
    for ext in "${extensions[@]}"; do
        [[ "$file" == *"$ext" ]] && return 0
    done
    return 1
}

# Process a flat directory (non-recursively)
process_flat_directory() {
    local dir="$1"
    for file in "$dir"/*; do
        [ -f "$file" ] && matches_extension "$file" && count_lines "$file"
    done
}

# Process a directory recursively
process_recursive_directory() {
    local dir="$1"
    while IFS= read -r -d '' file; do
        matches_extension "$file" && count_lines "$file"
    done < <(find "$dir" -type f -print0)
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        -t|--type)
            shift
            while [[ $# -gt 0 && "$1" != -* ]]; do
                extensions+=("$1")
                shift
            done
            ;;
        -p|--path)
            shift
            while [[ $# -gt 0 && "$1" != -* ]]; do
                flat_paths+=("$1")
                shift
            done
            ;;
        -pr|--path-recursive)
            shift
            while [[ $# -gt 0 && "$1" != -* ]]; do
                recursive_paths+=("$1")
                shift
            done
            ;;
        -tot|--total-only)
            total_only=true
            shift
            ;;
        -h|--help)
            print_help
            exit 0
            ;;
        -*)
            echo "Error: Unknown option '$1'"
            echo "Use -h or --help to see valid options."
            exit 1
            ;;
        *)
            files+=("$1")
            shift
            ;;
    esac
done


# Default to current directory if no path specified
if [[ ${#flat_paths[@]} -eq 0 && ${#recursive_paths[@]} -eq 0 ]]; then
    flat_paths+=(".")
fi

# Handle explicitly provided files
for file in "${files[@]}"; do
    [[ -f "$file" ]] && matches_extension "$file" && count_lines "$file"
done

# Handle flat directories
for path in "${flat_paths[@]}"; do
    [[ -d "$path" ]] && process_flat_directory "$path"
done

# Handle recursive directories
for path in "${recursive_paths[@]}"; do
    [[ -d "$path" ]] && process_recursive_directory "$path"
done

# Final summary
echo "found $total_lines lines in $total_files files."


