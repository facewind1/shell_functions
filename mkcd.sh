mkcd() {
    if [ $# -eq 0 ]; then
        echo "Usage: mkcd <directory_name>"
        return 1
    fi

    local dir="$1"
    if mkdir -p -- "$dir" && cd -- "$dir"; then
        pwd
    else
        echo "Error: Failed to create or enter directory '$dir'" >&2
        return 1
    fi
}
