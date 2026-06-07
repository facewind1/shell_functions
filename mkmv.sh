mkmv() {
  if [[ $# -ne 1 ]]; then
    echo "用法: mkmv <folder_name>"
    return 1
  fi

  local folder="$1"

  if [[ -e "$folder" ]]; then
    echo "错误: '$folder' 已存在！"
    return 1
  fi

  mkdir -p -- "$folder" || {
    echo "错误: 无法创建目录 '$folder'"
    return 1
  }

  # Move all files (including hidden) except the new folder
  find . -mindepth 1 -maxdepth 1 ! -name "$folder" -exec mv {} "$folder/" \;
  echo "✅ 已创建文件夹 '$folder' 并移入所有其他内容。"
}
