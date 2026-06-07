# 函数：将指定目录下的媒体文件按名称整理到同名子文件夹
# 用法：organize_media [目标目录]
music() {
    # 支持的媒体文件扩展名（小写）
    local extensions=("mp4" "flac" "mp3" "avi" "mov" "wmv" "m4a" "wav" "wma" "mkv" "webm" "m4v")

    # 目标目录：若提供参数则使用，否则使用当前目录
    local target_dir="${1:-$MUSIC_PATH}"

    # 转换为绝对路径，避免相对路径引起的问题
    if [[ "$target_dir" != /* ]]; then
        target_dir="$PWD/$target_dir"
    fi

    echo "处理目录: $target_dir"

    # 遍历每个扩展名
    for ext in "${extensions[@]}"; do
        echo "正在查找 .$ext 文件..."

        # 使用 find 查找当前目录下（不递归子目录）匹配的文件
        # 注意：使用 -maxdepth 1 只处理顶层文件，不处理已整理好的子文件夹内文件
        while IFS= read -r -d '' file; do
            # 获取文件名和基础名
            local filepath="$file"
            local filename=$(basename "$filepath")
            local filename_without_ext="${filename%.*}"

            echo "找到文件: $filename"

            # 创建同名文件夹
            local folder_name="$filename_without_ext"
            local folder_path="$target_dir/$folder_name"

            if [[ ! -d "$folder_path" ]]; then
                mkdir -p "$folder_path"
                echo "创建文件夹: $folder_name"
            else
                echo "文件夹已存在: $folder_name"
            fi

            # 移动文件
            mv "$filepath" "$folder_path/"
            echo "已移动文件 $filename 到 $folder_name/ 目录"
            echo "---"
        done < <(find "$target_dir" -maxdepth 1 -type f -iname "*.$ext" -print0 2>/dev/null)
    done

    echo "处理完成！"

    # 进入目标目录
    cd "$target_dir"
    echo "当前目录已切换至: $(pwd)"
}
