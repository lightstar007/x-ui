#!/bin/bash
# x-ui 0.3.2 一键安装（锁定版本）
#
# 安装包取自本仓库 release/，与 vaxilu/x-ui 官方 0.3.2 release 逐字节一致，安装前校验 SHA-256。
# 不会去官方仓库拉任何东西（官方 2026-12 起已是 1.0.x 重写版）。
#
#   交互安装：bash <(curl -Ls https://raw.githubusercontent.com/lightstar007/x-ui/main/install.sh)
#   免交互：  bash <(curl -Ls https://raw.githubusercontent.com/lightstar007/x-ui/main/install.sh) -u 用户名 -p 密码 -P 面板端口

REPO_RAW="${XUI_REPO_RAW:-https://raw.githubusercontent.com/lightstar007/x-ui/main}"
XUI_VERSION="0.3.2"
SHA256_amd64="ce907a33650b6a9a8bfa079db0ca04b666f67daa8e2ab837ed064479eebf1c4d"
SHA256_arm64="92137e4726396dee57b30eb8c9caf6864bd4faa6ff35f41cb33421b9229e623e"

red='\033[0;31m'
green='\033[0;32m'
yellow='\033[0;33m'
plain='\033[0m'

# check root
[[ $EUID -ne 0 ]] && echo -e "${red}错误：${plain} 必须使用root用户运行此脚本！\n" && exit 1

# check os
if [[ -f /etc/redhat-release ]]; then
    release="centos"
elif cat /etc/issue | grep -Eqi "debian"; then
    release="debian"
elif cat /etc/issue | grep -Eqi "ubuntu"; then
    release="ubuntu"
elif cat /etc/issue | grep -Eqi "centos|red hat|redhat"; then
    release="centos"
elif cat /proc/version | grep -Eqi "debian"; then
    release="debian"
elif cat /proc/version | grep -Eqi "ubuntu"; then
    release="ubuntu"
elif cat /proc/version | grep -Eqi "centos|red hat|redhat"; then
    release="centos"
else
    echo -e "${red}未检测到系统版本，请联系脚本作者！${plain}\n" && exit 1
fi

arch=$(arch)
if [[ $arch == "x86_64" || $arch == "x64" || $arch == "amd64" ]]; then
    arch="amd64"
elif [[ $arch == "aarch64" || $arch == "arm64" ]]; then
    arch="arm64"
else
    echo -e "${red}不支持的架构: ${arch}（x-ui 0.3.2 只有 amd64 和 arm64 安装包）${plain}" && exit 1
fi
echo "架构: ${arch}"

if [ $(getconf WORD_BIT) != '32' ] && [ $(getconf LONG_BIT) != '64' ]; then
    echo "本软件不支持 32 位系统(x86)，请使用 64 位系统(x86_64)，如果检测有误，请联系作者"
    exit 1
fi

os_version=""
if [[ -f /etc/os-release ]]; then
    os_version=$(awk -F'[= ."]' '/VERSION_ID/{print $3}' /etc/os-release)
fi
if [[ -z "$os_version" && -f /etc/lsb-release ]]; then
    os_version=$(awk -F'[= ."]+' '/DISTRIB_RELEASE/{print $2}' /etc/lsb-release)
fi
if [[ x"${release}" == x"centos" ]]; then
    if [[ ${os_version} -le 6 ]]; then
        echo -e "${red}请使用 CentOS 7 或更高版本的系统！${plain}\n" && exit 1
    fi
elif [[ x"${release}" == x"ubuntu" ]]; then
    if [[ ${os_version} -lt 16 ]]; then
        echo -e "${red}请使用 Ubuntu 16 或更高版本的系统！${plain}\n" && exit 1
    fi
elif [[ x"${release}" == x"debian" ]]; then
    if [[ ${os_version} -lt 8 ]]; then
        echo -e "${red}请使用 Debian 8 或更高版本的系统！${plain}\n" && exit 1
    fi
fi

# 免交互参数
opt_user="" opt_pass="" opt_port=""
while getopts "u:p:P:" opt; do
    case $opt in
        u) opt_user=$OPTARG ;;
        p) opt_pass=$OPTARG ;;
        P) opt_port=$OPTARG ;;
        *) echo "用法: install.sh [-u 用户名] [-p 密码] [-P 面板端口]"; exit 1 ;;
    esac
done
if [[ -n "$opt_user" && -z "$opt_pass" ]] || [[ -z "$opt_user" && -n "$opt_pass" ]]; then
    echo -e "${red}-u 和 -p 要一起给${plain}" && exit 1
fi

install_base() {
    if [[ x"${release}" == x"centos" ]]; then
        yum install wget curl tar -y
    else
        apt install wget curl tar -y
    fi
}

#This function will be called when user installed x-ui out of sercurity
config_after_install() {
    echo -e "${yellow}出于安全考虑，安装/更新完成后需要强制修改端口与账户密码${plain}"
    read -p "确认是否继续?[y/n]": config_confirm
    if [[ x"${config_confirm}" == x"y" || x"${config_confirm}" == x"Y" ]]; then
        read -p "请设置您的账户名:" config_account
        echo -e "${yellow}您的账户名将设定为:${config_account}${plain}"
        read -p "请设置您的账户密码:" config_password
        echo -e "${yellow}您的账户密码将设定为:${config_password}${plain}"
        read -p "请设置面板访问端口:" config_port
        echo -e "${yellow}您的面板访问端口将设定为:${config_port}${plain}"
        echo -e "${yellow}确认设定,设定中${plain}"
        if [[ -n "${config_account}" && -n "${config_password}" ]]; then
            /usr/local/x-ui/x-ui setting -username "${config_account}" -password "${config_password}"
            echo -e "${yellow}账户密码设定完成${plain}"
        else
            echo -e "${red}账户名或密码为空，未修改（默认 admin/admin），请及时修改${plain}"
        fi
        if [[ -n "${config_port}" ]]; then
            /usr/local/x-ui/x-ui setting -port "${config_port}"
            echo -e "${yellow}面板端口设定完成${plain}"
        else
            echo -e "${red}端口为空，未修改（默认 54321）${plain}"
        fi
    else
        echo -e "${red}已取消,所有设置项均为默认设置,请及时修改${plain}"
    fi
}

install_x-ui() {
    local tmp
    tmp=$(mktemp -d)

    # 1) 先下载、校验，失败就退出，不动机器上的任何东西
    echo -e "开始安装 x-ui v${XUI_VERSION}（锁定版本）"
    if ! curl -fL --retry 3 --max-time 300 -o "$tmp/x-ui.tar.gz" "${REPO_RAW}/release/x-ui-linux-${arch}.tar.gz"; then
        echo -e "${red}下载 x-ui 安装包失败，请确保服务器能访问 raw.githubusercontent.com${plain}"
        rm -rf "$tmp"; exit 1
    fi
    local want
    want=$(eval echo "\$SHA256_${arch}")
    if [[ "$(sha256sum "$tmp/x-ui.tar.gz" | awk '{print $1}')" != "$want" ]]; then
        echo -e "${red}安装包 SHA-256 校验失败，已中止（不会安装来源不明的包）${plain}"
        rm -rf "$tmp"; exit 1
    fi
    if ! curl -fsSL --retry 3 --max-time 60 -o "$tmp/x-ui.sh" "${REPO_RAW}/x-ui.sh" || ! bash -n "$tmp/x-ui.sh"; then
        echo -e "${red}下载管理脚本 x-ui.sh 失败，已中止${plain}"
        rm -rf "$tmp"; exit 1
    fi

    # 2) 识别现有版本：0.3.x 的 -v 输出版本号；1.0.x 不认 -v
    local prev="" fresh=1
    if [[ -x /usr/local/x-ui/x-ui ]]; then
        prev=$(timeout 5 /usr/local/x-ui/x-ui -v 2>/dev/null | head -1)
    fi
    if [[ -n "$prev" ]]; then
        echo -e "现有版本: ${prev}"
    elif [[ -e /usr/local/x-ui/x-ui ]]; then
        echo -e "现有版本: ${yellow}未知（不是 0.3.x，可能是 1.0.x）${plain}"
    fi

    # 3) 备份原有文件
    systemctl stop x-ui 2>/dev/null
    local bk="/root/x-ui-backup-$(date +%Y%m%d-%H%M%S)" p
    for p in /usr/local/x-ui /etc/x-ui /usr/bin/x-ui /etc/systemd/system/x-ui.service; do
        [[ -e "$p" || -L "$p" ]] || continue
        mkdir -p "$bk$(dirname "$p")"
        cp -a "$p" "$bk$p"
    done
    [[ -d "$bk" ]] && echo -e "${green}原有文件已备份到 ${bk}${plain}"

    # 4) 数据库：0.3.x 的保留；其他版本（如 1.0.x）的格式不兼容，移走（备份里有）
    if [[ -d /etc/x-ui ]]; then
        if [[ "$prev" =~ ^0\.3\. ]]; then
            fresh=0
            echo -e "保留原有数据库（账号、端口、入站、流量）"
        else
            rm -rf /etc/x-ui
            echo -e "${yellow}原有 /etc/x-ui 不是 0.3.x 格式，已移走（备份里有），0.3.2 使用全新数据库${plain}"
        fi
    fi

    # 5) 安装
    rm -rf /usr/local/x-ui /usr/bin/x-ui
    tar xzf "$tmp/x-ui.tar.gz" -C /usr/local/
    chmod +x /usr/local/x-ui/x-ui /usr/local/x-ui/bin/xray-linux-${arch}
    cp -f /usr/local/x-ui/x-ui.service /etc/systemd/system/x-ui.service
    install -m 755 "$tmp/x-ui.sh" /usr/bin/x-ui
    install -m 755 "$tmp/x-ui.sh" /usr/local/x-ui/x-ui.sh
    rm -rf "$tmp"

    # 6) 账号、密码、端口
    if [[ -n "$opt_user" ]]; then
        /usr/local/x-ui/x-ui setting -username "$opt_user" -password "$opt_pass" >/dev/null
        echo -e "${yellow}账户密码设定完成${plain}"
    fi
    if [[ -n "$opt_port" ]]; then
        /usr/local/x-ui/x-ui setting -port "$opt_port" >/dev/null
        echo -e "${yellow}面板端口设定完成: ${opt_port}${plain}"
    fi
    if [[ -z "$opt_user" && -z "$opt_port" && $fresh == 1 ]]; then
        if [[ -t 0 ]]; then
            config_after_install
        else
            echo -e "${red}非交互环境且未传 -u/-p/-P，面板为默认设置：端口 54321，账号密码 admin/admin，请及时修改${plain}"
        fi
    fi

    systemctl daemon-reload
    systemctl enable x-ui
    systemctl restart x-ui
    sleep 2
    if ! systemctl is-active --quiet x-ui; then
        echo -e "${red}x-ui 启动失败，请用 journalctl -u x-ui 查看日志${plain}"
        exit 1
    fi
    echo -e "${green}x-ui v${XUI_VERSION}${plain} 安装完成，面板已启动，"
    echo -e ""
    echo -e "x-ui 管理脚本使用方法: "
    echo -e "----------------------------------------------"
    echo -e "x-ui              - 显示管理菜单 (功能更多)"
    echo -e "x-ui start        - 启动 x-ui 面板"
    echo -e "x-ui stop         - 停止 x-ui 面板"
    echo -e "x-ui restart      - 重启 x-ui 面板"
    echo -e "x-ui status       - 查看 x-ui 状态"
    echo -e "x-ui enable       - 设置 x-ui 开机自启"
    echo -e "x-ui disable      - 取消 x-ui 开机自启"
    echo -e "x-ui log          - 查看 x-ui 日志"
    echo -e "x-ui v2-ui        - 迁移本机器的 v2-ui 账号数据至 x-ui"
    echo -e "x-ui update       - 重装 x-ui 0.3.2（数据保留）"
    echo -e "x-ui install      - 安装 x-ui 面板"
    echo -e "x-ui uninstall    - 卸载 x-ui 面板"
    echo -e "----------------------------------------------"
}

echo -e "${green}开始安装${plain}"
install_base
install_x-ui
