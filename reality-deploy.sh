#!/bin/bash

# Reality 多用户一键部署脚本 v1.0.0
# 作者: sanachanxd
# 项目: https://github.com/sanachanxd/reality-multiuser-deploy
# 协议: MIT License

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

print_ok() { echo -e "${GREEN}[✓]${NC} $1"; }
print_error() { echo -e "${RED}[✗]${NC} $1"; }
print_info() { echo -e "${BLUE}[i]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[!]${NC} $1"; }
print_title() { echo -e "${PURPLE}[★]${NC} $1"; }
print_step() { echo -e "${CYAN}[→]${NC} $1"; }

# 配置文件路径
CONFIG_FILE="/root/reality-config.json"
USERS_FILE="/root/reality-users.json"

# 脚本错误处理
set -e
trap 'echo -e "\n${RED}[✗] 哎呀出错了，检查一下上面的错误信息哦${NC}"; exit 1' ERR

# 检查是否为root用户
check_root() {
    if [[ $EUID -ne 0 ]]; then
        print_error "需要root权限才能运行哦: sudo bash $0"
        exit 1
    fi
}

# 获取服务器IP地址
get_server_ip() {
    print_info "正在获取服务器IP地址..."
    SERVER_IP=$(curl -s --connect-timeout 10 ipv4.icanhazip.com || curl -s --connect-timeout 10 ifconfig.me || echo "")
    if [[ -z "$SERVER_IP" ]]; then
        print_error "自动获取IP失败了"
        read -p "请手动输入服务器IP: " SERVER_IP
    fi
    print_ok "服务器IP: $SERVER_IP"
}

# 安装必要的系统依赖
install_dependencies() {
    print_info "正在安装系统依赖..."
    export DEBIAN_FRONTEND=noninteractive
    apt update -y >/dev/null 2>&1
    apt install -y curl wget unzip openssl qrencode net-tools jq >/dev/null 2>&1
    print_ok "依赖安装完成"
}

# 安装Xray核心程序
install_xray() {
    if [[ ! -f "/usr/local/bin/xray" ]]; then
        print_info "正在安装Xray核心..."
        bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install >/dev/null 2>&1
        print_ok "Xray安装完成"
    else
        print_ok "Xray已经安装过了"
    fi
}

# 生成随机UUID
generate_uuid() {
    if command -v /usr/local/bin/xray >/dev/null 2>&1; then
        /usr/local/bin/xray uuid
    elif command -v uuidgen >/dev/null 2>&1; then
        uuidgen
    else
        cat /proc/sys/kernel/random/uuid
    fi
}

# 生成Reality协议的密钥对
generate_reality_keys() {
    print_info "正在生成Reality密钥对..."
    
    if [[ ! -x "/usr/local/bin/xray" ]]; then
        print_error "Xray没有正确安装"
        exit 1
    fi
    
    local key_output=$(/usr/local/bin/xray x25519 2>/dev/null)
    
    if [[ -z "$key_output" ]]; then
        print_error "密钥生成失败了"
        exit 1
    fi
    
    # 兼容新老版本的输出格式
    if echo "$key_output" | grep -q "PrivateKey:"; then
        PRIVATE_KEY=$(echo "$key_output" | grep "PrivateKey:" | awk '{print $2}')
        PUBLIC_KEY=$(echo "$key_output" | grep "Password:" | awk '{print $2}')
    elif echo "$key_output" | grep -q "Private key:"; then
        PRIVATE_KEY=$(echo "$key_output" | grep "Private key:" | awk '{print $3}')
        PUBLIC_KEY=$(echo "$key_output" | grep "Public key:" | awk '{print $3}')
    else
        print_error "无法解析Xray的输出格式"
        exit 1
    fi
    
    if [[ -z "$PRIVATE_KEY" || -z "$PUBLIC_KEY" ]]; then
        print_error "密钥提取失败了"
        exit 1
    fi
    
    print_ok "密钥生成成功"
}

# 生成随机短ID
generate_short_id() {
    openssl rand -hex 8
}

# 显示详细的DNS设置教程
show_dns_guide() {
    local domain="$1"
    local subdomain=$(echo "$domain" | cut -d. -f1)
    local main_domain=$(echo "$domain" | cut -d. -f2-)
    
    clear
    echo ""
    print_title "DNS设置详细教程"
    echo ""
    
    print_info "需要添加的DNS记录:"
    echo "  类型: A"
    echo "  名称: $subdomain"
    echo "  值: $SERVER_IP"
    echo "  TTL: 300 (可选)"
    echo ""
    
    print_warning "各大服务商设置方法:"
    echo ""
    
    echo "📍 Cloudflare设置:"
    print_step "1. 登录 https://dash.cloudflare.com"
    print_step "2. 选择域名 $main_domain"
    print_step "3. 点击 'DNS' 选项卡"
    print_step "4. 点击 'Add record'"
    print_step "5. 填写信息:"
    echo "     Type: A"
    echo "     Name: $subdomain"
    echo "     IPv4 address: $SERVER_IP"
    echo "     Proxy status: DNS only (灰色云朵) ⚠️ 重要!"
    print_step "6. 点击 'Save'"
    echo ""
    
    echo "📍 腾讯云DNSPod设置:"
    print_step "1. 登录 https://console.dnspod.cn"
    print_step "2. 选择域名 $main_domain"
    print_step "3. 点击 '添加记录'"
    print_step "4. 填写信息:"
    echo "     主机记录: $subdomain"
    echo "     记录类型: A"
    echo "     记录值: $SERVER_IP"
    print_step "5. 点击 '保存'"
    echo ""
    
    echo "📍 阿里云DNS设置:"
    print_step "1. 登录 https://dns.console.aliyun.com"
    print_step "2. 选择域名 $main_domain"
    print_step "3. 点击 '添加记录'"
    print_step "4. 填写信息:"
    echo "     记录类型: A"
    echo "     主机记录: $subdomain"
    echo "     记录值: $SERVER_IP"
    print_step "5. 点击 '确认'"
    echo ""
    
    echo "📍 其他服务商:"
    print_step "找到DNS管理界面，添加A记录"
    print_step "记录名称/主机记录: $subdomain"
    print_step "记录值/IP地址: $SERVER_IP"
    echo ""
    
    print_warning "小贴士:"
    echo "  1. DNS记录生效需要1-10分钟"
    echo "  2. 如果使用CDN，记得关闭代理功能"
    echo "  3. 可以用 ping $domain 测试解析是否正确"
    echo ""
}

# 获取用户输入的配置参数
get_user_input() {
    clear
    echo ""
    print_title "Reality多用户服务器配置向导"
    echo ""
    
    # 设置监听端口
    while true; do
        read -p "请输入监听端口 (推荐443): " PORT
        PORT=${PORT:-443}
        if [[ "$PORT" =~ ^[0-9]+$ ]] && [ "$PORT" -ge 1 ] && [ "$PORT" -le 65535 ]; then
            break
        else
            print_error "请输入有效的端口号 (1-65535)"
        fi
    done
    
    # 设置伪装域名
    read -p "请输入伪装域名 (默认www.apple.com): " FAKE_DOMAIN
    FAKE_DOMAIN=${FAKE_DOMAIN:-"www.apple.com"}
    
    # 选择连接方式
    echo ""
    print_info "连接地址配置:"
    echo "1. 使用IP地址 (简单直接)"
    echo "2. 使用域名 (需要DNS设置，更隐蔽专业)"
    
    while true; do
        read -p "请选择 (1/2): " addr_choice
        case $addr_choice in
            1)
                CONNECT_ADDR="$SERVER_IP"
                break
                ;;
            2)
                while true; do
                    read -p "请输入连接域名 (如: proxy.example.com): " CONNECT_DOMAIN
                    if [[ -n "$CONNECT_DOMAIN" && "$CONNECT_DOMAIN" =~ ^[a-zA-Z0-9][a-zA-Z0-9\.-]*[a-zA-Z0-9]$ ]]; then
                        CONNECT_ADDR="$CONNECT_DOMAIN"
                        
                        # 显示DNS设置教程
                        show_dns_guide "$CONNECT_DOMAIN"
                        
                        read -p "DNS记录已添加完成? (y/n): " dns_confirm
                        if [[ "$dns_confirm" =~ ^[Yy]$ ]]; then
                            # 验证DNS解析
                            print_info "验证DNS解析中..."
                            if nslookup "$CONNECT_DOMAIN" >/dev/null 2>&1; then
                                local resolved_ip=$(nslookup "$CONNECT_DOMAIN" | grep -A 1 "Name:" | tail -1 | awk '{print $2}')
                                if [[ "$resolved_ip" == "$SERVER_IP" ]]; then
                                    print_ok "DNS解析正确: $CONNECT_DOMAIN → $SERVER_IP"
                                    break 2
                                else
                                    print_warning "DNS解析到: $resolved_ip，预期: $SERVER_IP"
                                    read -p "继续使用此域名? (y/n): " continue_anyway
                                    [[ "$continue_anyway" =~ ^[Yy]$ ]] && break 2
                                fi
                            else
                                print_warning "DNS解析验证失败，可能还未生效"
                                read -p "继续使用此域名? (y/n): " continue_anyway
                                [[ "$continue_anyway" =~ ^[Yy]$ ]] && break 2
                            fi
                        fi
                    else
                        print_error "请输入有效的域名格式"
                    fi
                done
                ;;
            *)
                print_error "请输入1或2"
                ;;
        esac
    done
    
    # 设置初始用户数量
    echo ""
    while true; do
        read -p "请输入初始用户数量 (1-100, 默认3): " USER_COUNT
        USER_COUNT=${USER_COUNT:-3}
        if [[ "$USER_COUNT" =~ ^[0-9]+$ ]] && [ "$USER_COUNT" -ge 1 ] && [ "$USER_COUNT" -le 100 ]; then
            break
        else
            print_error "请输入有效的用户数量 (1-100)"
        fi
    done
    
    print_ok "配置收集完成"
}

# 创建系统服务文件
create_systemd_service() {
    print_info "创建系统服务文件..."
    
    systemctl stop xray >/dev/null 2>&1 || true
    systemctl disable xray >/dev/null 2>&1 || true
    
    cat > /etc/systemd/system/xray.service << 'EOF'
[Unit]
Description=Xray Service
Documentation=https://github.com/xtls
After=network.target nss-lookup.target

[Service]
User=root
Group=root
CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
AmbientCapabilities=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
NoNewPrivileges=true
ExecStart=/usr/local/bin/xray run -config /usr/local/etc/xray/config.json
Restart=on-failure
RestartPreventExitStatus=23
LimitNPROC=10000
LimitNOFILE=1000000

[Install]
WantedBy=multi-user.target
EOF
    
    print_ok "服务文件创建完成"
}

# 生成多个用户的配置信息
generate_users() {
    print_info "正在生成$USER_COUNT个用户配置..."
    
    USERS_JSON="["
    CLIENTS_JSON=""
    
    for ((i=1; i<=USER_COUNT; i++)); do
        USER_UUID=$(generate_uuid)
        USER_NAME="user$(printf "%02d" $i)"
        
        # 添加到用户列表JSON
        if [[ $i -gt 1 ]]; then
            USERS_JSON+=","
            CLIENTS_JSON+=","
        fi
        
        USERS_JSON+="{\"id\":$i,\"name\":\"$USER_NAME\",\"uuid\":\"$USER_UUID\",\"created\":\"$(date)\"}"
        
        # 添加到Xray客户端配置JSON
        CLIENTS_JSON+="{\"id\":\"$USER_UUID\",\"flow\":\"xtls-rprx-vision\"}"
    done
    
    USERS_JSON+="]"
    
    # 保存用户信息到文件
    echo "$USERS_JSON" | jq . > "$USERS_FILE"
    
    print_ok "用户配置生成完成"
}

# 创建Xray的配置文件
create_xray_config() {
    print_info "创建Xray多用户配置文件..."
    
    cat > /usr/local/etc/xray/config.json << EOF
{
  "log": {
    "loglevel": "info"
  },
  "inbounds": [
    {
      "port": $PORT,
      "protocol": "vless",
      "settings": {
        "clients": [$CLIENTS_JSON],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "tcp",
        "security": "reality",
        "realitySettings": {
          "dest": "$FAKE_DOMAIN:443",
          "serverNames": ["$FAKE_DOMAIN"],
          "privateKey": "$PRIVATE_KEY",
          "shortIds": ["$SHORT_ID"]
        }
      }
    }
  ],
  "outbounds": [
    {
      "protocol": "freedom",
      "settings": {
        "domainStrategy": "UseIP"
      }
    }
  ]
}
EOF
    
    # 验证配置文件语法
    if ! /usr/local/bin/xray -test -config /usr/local/etc/xray/config.json >/dev/null 2>&1; then
        print_error "配置文件语法有问题"
        exit 1
    fi
    
    print_ok "配置文件创建完成"
}

# 配置系统防火墙
setup_firewall() {
    print_info "配置防火墙..."
    
    if ! command -v ufw >/dev/null 2>&1; then
        apt install -y ufw >/dev/null 2>&1
    fi
    
    ufw allow ssh >/dev/null 2>&1
    ufw allow $PORT >/dev/null 2>&1
    echo "y" | ufw enable >/dev/null 2>&1
    
    print_ok "防火墙配置完成"
}

# 启动Xray服务
start_service() {
    print_info "启动Xray服务..."
    
    systemctl daemon-reload
    systemctl enable xray >/dev/null 2>&1
    systemctl start xray
    
    sleep 3
    
    if ! systemctl is-active --quiet xray; then
        print_error "Xray服务启动失败"
        journalctl -u xray --no-pager -n 10
        exit 1
    fi
    
    if ! ss -tlnp | grep -q ":$PORT"; then
        print_error "端口$PORT没有在监听"
        exit 1
    fi
    
    print_ok "服务启动成功"
}

# 生成客户端配置文件
generate_client_configs() {
    print_info "生成客户端配置..."
    
    # 创建客户端配置目录
    mkdir -p /root/reality-clients
    
    # 为每个用户生成配置
    local user_configs="["
    
    while IFS= read -r user; do
        local user_name=$(echo "$user" | jq -r '.name')
        local user_uuid=$(echo "$user" | jq -r '.uuid')
        local user_id=$(echo "$user" | jq -r '.id')
        
        # 生成vless连接链接
        local vless_link="vless://$user_uuid@$CONNECT_ADDR:$PORT?encryption=none&flow=xtls-rprx-vision&security=reality&sni=$FAKE_DOMAIN&fp=chrome&pbk=$PUBLIC_KEY&sid=$SHORT_ID&type=tcp&headerType=none#Reality-$user_name"
        
        # 保存单个用户的配置文件
        cat > "/root/reality-clients/$user_name.txt" << EOF
用户: $user_name
UUID: $user_uuid
连接链接: $vless_link
EOF
        
        # 生成二维码文件
        echo "$vless_link" | qrencode -t ANSIUTF8 > "/root/reality-clients/$user_name-qr.txt" 2>/dev/null || true
        
        # 添加到总配置JSON
        if [[ $user_id -gt 1 ]]; then
            user_configs+=","
        fi
        user_configs+="{\"name\":\"$user_name\",\"uuid\":\"$user_uuid\",\"vless_link\":\"$vless_link\"}"
        
    done < <(jq -c '.[]' "$USERS_FILE")
    
    user_configs+="]"
    
    # 保存完整的配置信息
    cat > "$CONFIG_FILE" << EOF
{
  "server_info": {
    "server_ip": "$SERVER_IP",
    "connect_addr": "$CONNECT_ADDR",
    "port": $PORT,
    "fake_domain": "$FAKE_DOMAIN",
    "user_count": $USER_COUNT,
    "created_time": "$(date)"
  },
  "connection_params": {
    "public_key": "$PUBLIC_KEY",
    "private_key": "$PRIVATE_KEY",
    "short_id": "$SHORT_ID"
  },
  "users": $user_configs
}
EOF
    
    print_ok "客户端配置生成完成"
}

# 显示部署完成的结果
show_results() {
    clear
    echo ""
    echo "========================================================"
    print_title "Reality多用户服务器部署成功！"
    echo "========================================================"
    echo ""
    
    print_info "服务器信息:"
    echo "  服务器IP: $SERVER_IP"
    echo "  连接地址: $CONNECT_ADDR"
    echo "  端口: $PORT"
    echo "  伪装域名: $FAKE_DOMAIN"
    echo "  用户数量: $USER_COUNT"
    echo ""
    
    print_info "连接参数:"
    echo "  公钥: $PUBLIC_KEY"
    echo "  短ID: $SHORT_ID"
    echo ""
    
    print_warning "用户配置 (前3个用户):"
    echo ""
    
    local count=0
    while IFS= read -r user && [[ $count -lt 3 ]]; do
        local user_name=$(echo "$user" | jq -r '.name')
        local user_uuid=$(echo "$user" | jq -r '.uuid')
        local vless_link=$(echo "$user" | jq -r '.vless_link')
        
        echo "👤 用户: $user_name"
        echo "   UUID: $user_uuid"
        echo "   链接: $vless_link"
        echo ""
        
        ((count++))
    done < <(jq -c '.users[]' "$CONFIG_FILE")
    
    if [[ $USER_COUNT -gt 3 ]]; then
        echo "   ... 还有 $((USER_COUNT-3)) 个用户"
        echo ""
    fi
    
    print_info "配置文件位置:"
    echo "  主配置: $CONFIG_FILE"
    echo "  用户列表: $USERS_FILE"
    echo "  客户端配置: /root/reality-clients/"
    echo ""
    
    print_info "管理命令:"
    echo "  查看所有用户: ./$(basename $0) users"
    echo "  添加用户: ./$(basename $0) add-user"
    echo "  删除用户: ./$(basename $0) del-user"
    echo "  查看状态: systemctl status xray"
    echo "  查看日志: journalctl -u xray -f"
    echo ""
    
    print_warning "温馨提示:"
    echo "  1. 请保存好配置文件"
    echo "  2. 每个用户有独立的UUID和配置"
    echo "  3. 支持TikTok、YouTube等所有应用"
    echo "  4. 可随时添加/删除用户"
    echo ""
    echo "========================================================"
    print_ok "部署完成！$USER_COUNT个用户可以开始使用了！"
    echo "========================================================"
}

# 显示所有用户的信息和连接
show_all_users() {
    if [[ ! -f "$USERS_FILE" ]]; then
        print_error "用户文件不存在"
        return 1
    fi
    
    print_title "所有用户信息"
    echo ""
    
    # 获取服务器配置信息
    local server_config=$(jq -r '.server_info' "$CONFIG_FILE" 2>/dev/null || echo '{}')
    local connect_addr=$(echo "$server_config" | jq -r '.connect_addr // empty')
    local port=$(echo "$server_config" | jq -r '.port // empty')
    local fake_domain=$(echo "$server_config" | jq -r '.fake_domain // empty')
    local public_key=$(jq -r '.connection_params.public_key // empty' "$CONFIG_FILE" 2>/dev/null)
    local short_id=$(jq -r '.connection_params.short_id // empty' "$CONFIG_FILE" 2>/dev/null)
    
    local user_count=1
    while IFS= read -r user; do
        local user_name=$(echo "$user" | jq -r '.name')
        local user_uuid=$(echo "$user" | jq -r '.uuid')
        local created=$(echo "$user" | jq -r '.created')
        
        # 生成vless链接
        local vless_link="vless://$user_uuid@$connect_addr:$port?encryption=none&flow=xtls-rprx-vision&security=reality&sni=$fake_domain&fp=chrome&pbk=$public_key&sid=$short_id&type=tcp&headerType=none#Reality-$user_name"
        
        echo "👤 用户 $user_count: $user_name"
        echo "   UUID: $user_uuid"
        echo "   创建时间: $(echo $created | cut -d' ' -f1-2)"
        echo "   连接链接: $vless_link"
        echo ""
        
        # 显示二维码
        if [[ -f "/root/reality-clients/$user_name-qr.txt" ]]; then
            echo "   二维码:"
            cat "/root/reality-clients/$user_name-qr.txt" 2>/dev/null || echo "   二维码文件读取失败"
            echo ""
        fi
        
        echo "   ────────────────────────────────────────"
        echo ""
        
        ((user_count++))
    done < <(jq -c '.[]' "$USERS_FILE")
    
    print_info "总用户数: $(jq '. | length' "$USERS_FILE")"
}

# 添加新用户
add_user() {
    if [[ ! -f "$USERS_FILE" ]]; then
        print_error "系统未初始化"
        return 1
    fi
    
    read -p "请输入新用户名: " new_user_name
    if [[ -z "$new_user_name" ]]; then
        print_error "用户名不能为空"
        return 1
    fi
    
    # 检查用户名是否已存在
    if jq -e ".[] | select(.name == \"$new_user_name\")" "$USERS_FILE" >/dev/null 2>&1; then
        print_error "用户名已存在"
        return 1
    fi
    
    # 生成新用户的配置
    local new_uuid=$(generate_uuid)
    local new_id=$(($(jq '. | length' "$USERS_FILE") + 1))
    
    # 添加到用户文件
    local new_user="{\"id\":$new_id,\"name\":\"$new_user_name\",\"uuid\":\"$new_uuid\",\"created\":\"$(date)\"}"
    jq ". += [$new_user]" "$USERS_FILE" > "${USERS_FILE}.tmp" && mv "${USERS_FILE}.tmp" "$USERS_FILE"
    
    # 添加到Xray配置
    local new_client="{\"id\":\"$new_uuid\",\"flow\":\"xtls-rprx-vision\"}"
    jq ".inbounds[0].settings.clients += [$new_client]" /usr/local/etc/xray/config.json > /tmp/xray-config.tmp && mv /tmp/xray-config.tmp /usr/local/etc/xray/config.json
    
    # 重启Xray服务
    systemctl restart xray
    
    # 生成客户端配置
    local server_config=$(jq -r '.server_info' "$CONFIG_FILE")
    local connect_addr=$(echo "$server_config" | jq -r '.connect_addr')
    local port=$(echo "$server_config" | jq -r '.port')
    local fake_domain=$(echo "$server_config" | jq -r '.fake_domain')
    local public_key=$(jq -r '.connection_params.public_key' "$CONFIG_FILE")
    local short_id=$(jq -r '.connection_params.short_id' "$CONFIG_FILE")
    
    local vless_link="vless://$new_uuid@$connect_addr:$port?encryption=none&flow=xtls-rprx-vision&security=reality&sni=$fake_domain&fp=chrome&pbk=$public_key&sid=$short_id&type=tcp&headerType=none#Reality-$new_user_name"
    
    # 保存用户配置文件
    cat > "/root/reality-clients/$new_user_name.txt" << EOF
用户: $new_user_name
UUID: $new_uuid
连接链接: $vless_link
EOF
    
    echo "$vless_link" | qrencode -t ANSIUTF8 > "/root/reality-clients/$new_user_name-qr.txt" 2>/dev/null || true
    
    print_ok "用户 $new_user_name 添加成功"
    echo ""
    print_info "连接链接:"
    echo "$vless_link"
    echo ""
    print_info "二维码:"
    cat "/root/reality-clients/$new_user_name-qr.txt" 2>/dev/null || echo "二维码生成失败"
}

# 删除用户
delete_user() {
    if [[ ! -f "$USERS_FILE" ]]; then
        print_error "系统未初始化"
        return 1
    fi
    
    show_all_users
    echo ""
    read -p "请输入要删除的用户名: " del_user_name
    
    if [[ -z "$del_user_name" ]]; then
        print_error "用户名不能为空"
        return 1
    fi
    
    # 检查用户是否存在
    local user_uuid=$(jq -r ".[] | select(.name == \"$del_user_name\") | .uuid" "$USERS_FILE")
    if [[ -z "$user_uuid" || "$user_uuid" == "null" ]]; then
        print_error "用户不存在"
        return 1
    fi
    
    # 确认删除操作
    read -p "确认删除用户 $del_user_name? (y/N): " confirm
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        print_info "取消删除"
        return 0
    fi
    
    # 从用户文件中删除
    jq "map(select(.name != \"$del_user_name\"))" "$USERS_FILE" > "${USERS_FILE}.tmp" && mv "${USERS_FILE}.tmp" "$USERS_FILE"
    
    # 从Xray配置中删除
    jq ".inbounds[0].settings.clients = [.inbounds[0].settings.clients[] | select(.id != \"$user_uuid\")]" /usr/local/etc/xray/config.json > /tmp/xray-config.tmp && mv /tmp/xray-config.tmp /usr/local/etc/xray/config.json
    
    # 删除客户端配置文件
    rm -f "/root/reality-clients/$del_user_name.txt"
    rm -f "/root/reality-clients/$del_user_name-qr.txt"
    
    # 重启Xray服务
    systemctl restart xray
    
    print_ok "用户 $del_user_name 删除成功"
}

# 显示主菜单
show_menu() {
    echo ""
    echo "========================================"
    echo "    Reality 多用户管理脚本 v1.0.0"
    echo "========================================"
    echo ""
    echo "1. 全新部署Reality多用户"
    echo "2. 查看所有用户"
    echo "3. 添加用户"
    echo "4. 删除用户"
    echo "5. 查看配置信息"
    echo "6. 重新生成密钥"
    echo "7. 服务管理"
    echo "8. 连接测试"
    echo "9. 完全卸载"
    echo "0. 退出"
    echo ""
    read -p "请选择 [0-9]: " choice
}

# 主程序函数
main() {
    clear
    echo ""
    print_title "Reality 多用户一键部署脚本 v1.0.0"
    print_info "作者: sanachanxd | 项目: https://github.com/sanachanxd/reality-multiuser-deploy"
    echo ""
    
    check_root
    
    # 处理命令行参数
    case "${1:-}" in
        "users"|"list")
            show_all_users
            exit 0
            ;;
        "add-user"|"add")
            add_user
            exit 0
            ;;
        "del-user"|"delete"|"del")
            delete_user
            exit 0
            ;;
        "install"|"deploy")
            # 直接部署模式
            get_server_ip
            install_dependencies
            install_xray
            create_systemd_service
            generate_reality_keys
            SHORT_ID=$(generate_short_id)
            get_user_input
            generate_users
            create_xray_config
            setup_firewall
            start_service
            generate_client_configs
            show_results
            exit 0
            ;;
    esac
    
    # 交互式菜单模式
    while true; do
        show_menu
        case $choice in
            1)
                get_server_ip
                install_dependencies
                install_xray
                create_systemd_service
                generate_reality_keys
                SHORT_ID=$(generate_short_id)
                get_user_input
                generate_users
                create_xray_config
                setup_firewall
                start_service
                generate_client_configs
                show_results
                ;;
            2)
                show_all_users
                ;;
            3)
                add_user
                ;;
            4)
                delete_user
                ;;
            5)
                if [[ -f "$CONFIG_FILE" ]]; then
                    cat "$CONFIG_FILE" | jq .
                else
                    print_error "配置文件不存在"
                fi
                ;;
            6)
                print_info "重新生成密钥中..."
                generate_reality_keys
                SHORT_ID=$(generate_short_id)
                sed -i "s/\"privateKey\": \".*\"/\"privateKey\": \"$PRIVATE_KEY\"/" /usr/local/etc/xray/config.json
                sed -i "s/\"shortIds\": \[\".*\"\]/\"shortIds\": [\"$SHORT_ID\"]/" /usr/local/etc/xray/config.json
                systemctl restart xray
                print_ok "密钥已更新"
                ;;
            7)
                echo "1. 启动  2. 停止  3. 重启  4. 状态  5. 日志"
                read -p "选择: " svc_choice
                case $svc_choice in
                    1) systemctl start xray && print_ok "服务已启动" ;;
                    2) systemctl stop xray && print_ok "服务已停止" ;;
                    3) systemctl restart xray && print_ok "服务已重启" ;;
                    4) systemctl status xray ;;
                    5) journalctl -u xray -f ;;
                esac
                ;;
            8)
                print_info "Reality服务测试中..."
                systemctl is-active --quiet xray && print_ok "服务运行正常" || print_error "服务未运行"
                ;;
            9)
                read -p "确认完全卸载? (y/N): " confirm
                if [[ "$confirm" =~ ^[Yy]$ ]]; then
                    systemctl stop xray >/dev/null 2>&1
                    systemctl disable xray >/dev/null 2>&1
                    rm -rf /usr/local/bin/xray /usr/local/etc/xray /etc/systemd/system/xray.service
                    rm -rf "$CONFIG_FILE" "$USERS_FILE" /root/reality-clients
                    systemctl daemon-reload
                    print_ok "Reality服务已完全卸载"
                fi
                ;;
            0)
                print_ok "感谢使用Reality多用户部署脚本！"
                exit 0
                ;;
            *)
                print_error "无效选择"
                ;;
        esac
        [[ $choice != 4 && $choice != 5 && $choice != 7 ]] && read -p "按回车继续..."
    done
}

# 运行主程序
main "$@"
