# 函数：将本地音乐目录中新增的文件夹同步到远程服务器
# 用法：mpush [本地目录] [远程用户@主机:远程路径]
mpush() {
    # 默认配置
    # local REMOTE_USER="xxx"
    # local REMOTE_HOST="your-domain"
    # local REMOTE_PATH="/home/user/xxxxx"
    # local LOCAL_PATH="/xxxxxxxx"

    # 支持参数覆盖：第一个参数为本地目录，第二个参数为远程目标（格式 user@host:path）
    if [[ -n "$1" ]]; then
        LOCAL_PATH="$1"
    fi
    if [[ -n "$2" ]]; then
        # 解析第二个参数，格式如 "user@your-domain:/home/user/xxxxx"
        # 也可以直接替换整个 SSH_TARGET 和 REMOTE_PATH
        local remote_spec="$2"
        # 提取 user@host 部分和路径部分
        if [[ "$remote_spec" =~ ^([^:]+):(.*)$ ]]; then
            SSH_TARGET="${match[1]}"
            REMOTE_PATH="${match[2]}"
        else
            echo "错误：远程参数格式应为 user@host:path" >&2
            return 1
        fi
    else
        SSH_TARGET="${REMOTE_USER}@${REMOTE_HOST}"
    fi

    echo "本地音乐目录: $LOCAL_PATH"
    echo "远程音乐目录: ${SSH_TARGET}:${REMOTE_PATH}"

    # 检查本地目录是否存在
    if [[ ! -d "$LOCAL_PATH" ]]; then
        echo "错误: 本地目录 $LOCAL_PATH 不存在!" >&2
        return 1
    fi

    # 获取本地和远程的文件夹列表
    echo "正在获取本地文件夹列表..."
    local LOCAL_FOLDERS=$(find "$LOCAL_PATH" -mindepth 1 -maxdepth 1 -type d -exec basename {} \; 2>/dev/null | sort)

    echo "正在获取远程服务器文件夹列表..."
    local REMOTE_FOLDERS=$(ssh ${SSH_TARGET} "find '${REMOTE_PATH}' -mindepth 1 -maxdepth 1 -type d -exec basename {} \; 2>/dev/null" 2>/dev/null | sort)

    # 计算需要上传的文件夹（本地有但远程没有）
    local FOLDERS_TO_UPLOAD
    if [[ -n "$REMOTE_FOLDERS" ]]; then
        FOLDERS_TO_UPLOAD=$(comm -23 <(echo "$LOCAL_FOLDERS") <(echo "$REMOTE_FOLDERS"))
    else
        FOLDERS_TO_UPLOAD="$LOCAL_FOLDERS"
    fi

    local local_count=$(echo "$LOCAL_FOLDERS" | wc -l)
    local remote_count=$(echo "$REMOTE_FOLDERS" | wc -l)
    local upload_count=$(echo "$FOLDERS_TO_UPLOAD" | wc -l)

    echo "本地文件夹数量: $local_count"
    echo "远程文件夹数量: $remote_count"
    echo "待上传的文件夹数量: $upload_count"

    # 显示并上传
    if [[ -n "$FOLDERS_TO_UPLOAD" ]]; then
        echo "待上传的文件夹列表:"
        echo "$FOLDERS_TO_UPLOAD"

        # 逐个上传
        while IFS= read -r folder; do
            if [[ -n "$folder" ]]; then
                echo "正在上传文件夹: $folder"
                rsync -avz "$LOCAL_PATH/$folder/" "${SSH_TARGET}:${REMOTE_PATH}/$folder/"
                if [[ $? -eq 0 ]]; then
                    echo "  ✓ 成功上传: $folder"
                else
                    echo "  ✗ 上传失败: $folder" >&2
                fi
            fi
        done <<< "$FOLDERS_TO_UPLOAD"
    else
        echo "远程服务器已包含所有本地文件夹，无需上传。"
    fi

    echo "同步任务完成！"
}
