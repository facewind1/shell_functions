# 函数：通过外网服务器拉取 Docker 镜像并导入本地
# 用法：dkpull <image_name>
# 环境变量（可选）：
#   DKPULL_HOST - 外网服务器地址（默认：your-outside-server.com）
#   DKPULL_USER - 外网服务器用户名（默认：user）
dkpull() {
    # 检查参数
    if [[ $# -ne 1 ]]; then
        echo "Usage: dkpull <image_name>" >&2
        return 1
    fi

    local IMAGE="$1"
    local SAFE_NAME=$(echo "$IMAGE" | tr '/:' '_')
    local TMP_FILE="/tmp/${SAFE_NAME}.tar"
    local REMOTE_TMP="/tmp/${SAFE_NAME}.tar"

    # 外网服务器配置：优先使用环境变量，否则用默认值
    local OUT_HOST="${DKPULL_HOST:-your-outside-server.com}"
    local OUT_USER="${DKPULL_USER:-user}"

    # 检查必要命令是否存在
    for cmd in ssh scp docker; do
        if ! command -v "$cmd" &>/dev/null; then
            echo "错误: 未找到命令 '$cmd'，请先安装。" >&2
            return 1
        fi
    done

    echo "[*] 触发外网服务器拉取: $OUT_USER@$OUT_HOST"

    # 在外网服务器上拉取并保存镜像
    ssh "$OUT_USER@$OUT_HOST" bash <<EOF
        set -e
        echo "[OUT] 拉取镜像: $IMAGE"
        docker pull $IMAGE
        echo "[OUT] 保存镜像到: $REMOTE_TMP"
        docker save $IMAGE -o $REMOTE_TMP
        echo "[OUT] 完成."
EOF
    if [[ $? -ne 0 ]]; then
        echo "错误: 外网服务器操作失败" >&2
        return 1
    fi

    echo "[*] 复制镜像压缩包回本地..."
    scp "$OUT_USER@$OUT_HOST:$REMOTE_TMP" "$TMP_FILE"
    if [[ $? -ne 0 ]]; then
        echo "错误: 复制文件失败" >&2
        return 1
    fi

    echo "[*] 导入镜像到本地 Docker..."
    docker load -i "$TMP_FILE"
    if [[ $? -ne 0 ]]; then
        echo "错误: 导入镜像失败" >&2
        rm -f "$TMP_FILE"
        ssh "$OUT_USER@$OUT_HOST" "rm -f $REMOTE_TMP" 2>/dev/null
        return 1
    fi

    echo "[*] 清理临时文件..."
    rm -f "$TMP_FILE"
    ssh "$OUT_USER@$OUT_HOST" "rm -f $REMOTE_TMP" 2>/dev/null

    echo "[✅] 镜像 '$IMAGE' 已就绪"
}
