#!/bin/bash
export LC_ALL=C.UTF-8
export LANG=C.UTF-8

# 批量远程执行（pssh / ssh host 'bash -s'）时没有 tty，任何交互提示都会卡住或失败
export DEBIAN_FRONTEND=noninteractive   # debconf 对话框一律用默认值
export NEEDRESTART_MODE=a               # needrestart 自动重启服务，不弹菜单
# -o DPkg::Lock::Timeout：新机器开机时 unattended-upgrades 常占着 dpkg 锁，等它而不是直接报错退出
# --force-confdef/confold：dpkg 配置文件冲突时有默认答案就用默认答案，否则保留本地改过的旧配置
APT_GET=(apt-get -y -q -o DPkg::Lock::Timeout=600 \
         -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)

#sed -i 's/archive.ubuntu.com/mirrors.aliyun.com/g' /etc/apt/sources.list

"${APT_GET[@]}" update
"${APT_GET[@]}" --with-new-pkgs upgrade
#apt install -y tzdata
ln -snf /usr/share/zoneinfo/Asia/Singapore /etc/localtime && echo 'Asia/Singapore' > /etc/timezone


"${APT_GET[@]}" install lrzsz tree vim dnsutils zip unzip wget curl telnet sysstat tar less screen jq iptables rsync vnstat iftop nethogs
# iputils-ping iproute2 git
#apt install -y  python3 python3-dev python3-pip mysql-client libmysqlclient-dev 


# 注意 "~/.vimrc" 加引号时 ~ 不会展开，原写法判断永远为真
if [ ! -f "$HOME/.vimrc" ]; then
    echo "set vimrc"
    curl -fsSL -o /tmp/vimrc https://cdn.jsdelivr.net/gh/WillGhost/op/vimrc && \
    grep -n =========== /tmp/vimrc |awk -F: '{print $1}' |xargs -I {} sed -n '{},1000p' /tmp/vimrc > ~/.vimrc && \
    rm -f /tmp/vimrc
fi

# vim 自带 svelte 文件类型识别，但没有配色规则；用自带的 html/typescript/css 拼一个
mkdir -p ~/.vim/syntax
cat > ~/.vim/syntax/svelte.vim << 'EOF'
" Svelte = HTML + TypeScript + CSS + {模板表达式}
if exists('b:current_syntax') | finish | endif
runtime! syntax/html.vim
unlet! b:current_syntax
syntax include @svelteTS syntax/typescript.vim
unlet! b:current_syntax

syntax region svelteScript matchgroup=htmlTag start=+<script\>[^>]*>+ end=+</script>+ contains=@svelteTS keepend
syntax region svelteExpr matchgroup=Special start=+{+ end=+}+ contains=@svelteTS,svelteExpr containedin=htmlTag,htmlString,htmlValue,htmlH1,htmlH2,htmlH4,htmlLink,htmlBold
syntax match svelteBlock +{[#:/@]\w\++hs=s+1 contained containedin=svelteExpr
highlight default link svelteBlock Statement
syntax sync fromstart
let b:current_syntax = 'svelte'
EOF


# 先下到临时文件，成功且非空才替换；直接 -o ~/.bashrc 遇到 404/断网会把 .bashrc 写成空文件或错误页
grep -q history-search-backward ~/.bashrc || {
    curl -fsSL -o /tmp/bashrc.new https://cdn.jsdelivr.net/gh/WillGhost/op/bashrc && [ -s /tmp/bashrc.new ] && \
    cp ~/.bashrc ~/.bashrc_$(date +%Y%m%d%H%M%S) && mv /tmp/bashrc.new ~/.bashrc
    rm -f /tmp/bashrc.new
}

grep -q '^export HISTCONTROL=' ~/.bashrc \
  && sed -i 's/^export HISTCONTROL=.*/export HISTCONTROL="erasedups"/' ~/.bashrc \
  || echo 'export HISTCONTROL="erasedups"' >> ~/.bashrc

grep -q 'PROCPS_FROMLEN' ~/.bashrc || echo 'export PROCPS_FROMLEN=43' >> ~/.bashrc

# -f：下载失败不落盘，否则 404 页面会被存成 iptables.sh，之后因文件已存在永远不再重下
[ -e /etc/iptables.sh ] || curl -fsSL -o /etc/iptables.sh https://cdn.jsdelivr.net/gh/WillGhost/op/iptables.sh

echo '# 允许 Tab 键循环遍历补全候选项
"\t": menu-complete
# 允许 Shift+Tab 反向循环（可选）
"\e[Z": menu-complete-backward

# 关键：开启菜单完成显示，并配合颜色区分
set show-all-if-ambiguous on
set menu-complete-display-prefix on' > ~/.inputrc

#mkdir /root/.pip/ && echo '[global]\nindex-url = https://mirrors.aliyun.com/pypi/simple' > ~/.pip/pip.conf
#pip3 install ipython && \

[ -e /etc/rc.local ] || echo '#!/usr/bin/bash' > /etc/rc.local
chmod +x /etc/rc.local
systemctl enable rc-local

# 批量跑时 GitHub API 未认证限流 60 次/小时/IP，被限流时 tag_name 为 null；先下到临时文件再替换
NEXTTRACE_VERSION=$(curl -fsSL https://api.github.com/repos/sjlleo/nexttrace/releases/latest | jq -r .tag_name)
if [ -n "$NEXTTRACE_VERSION" ] && [ "$NEXTTRACE_VERSION" != "null" ]; then
    curl -fsSL -o /usr/local/sbin/nexttrace.new https://github.com/sjlleo/nexttrace/releases/download/${NEXTTRACE_VERSION}/nexttrace_linux_amd64 && \
    chmod +x /usr/local/sbin/nexttrace.new && mv /usr/local/sbin/nexttrace.new /usr/local/sbin/nexttrace
    rm -f /usr/local/sbin/nexttrace.new
else
    echo "nexttrace: 获取版本失败（可能被 GitHub API 限流），跳过"
fi

# apt-get install tcptraceroute
# wget http://www.vdberg.org/~richard/tcpping


#RUN wget -q https://gomirrors.org/dl/go/go1.16.3.linux-amd64.tar.gz && \
#  rm -rf /usr/local/go && tar -C /usr/local -xzf go1.16.3.linux-amd64.tar.gz && \
#  rm -f go1.16.3.linux-amd64.tar.gz
#ENV PATH=$PATH:/usr/local/go/bin

id hehe >/dev/null 2>&1 || { groupadd -g 2000 hehe && useradd -m -g 2000 -u 2000 hehe -s /bin/bash && cp /root/.bashrc /home/hehe/.bashrc && cp /root/.vimrc /home/hehe/.vimrc && chown -R hehe /home/hehe/; }

grep -q '^ClientAliveInterval' /etc/ssh/sshd_config || sed -i 's/#ClientAliveInterval 0/ClientAliveInterval 120/' /etc/ssh/sshd_config
# reload 不断开当前连接；Ubuntu 服务名是 ssh，部分发行版是 sshd
sshd -t && (systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null)

grep -q '^SystemMaxUse' /etc/systemd/journald.conf || echo 'SystemMaxUse=2G' >> '/etc/systemd/journald.conf'
grep -q '^RuntimeMaxUse' /etc/systemd/journald.conf || echo 'RuntimeMaxUse=30M' >> '/etc/systemd/journald.conf'
grep -q '^MaxRetentionSec' /etc/systemd/journald.conf || echo 'MaxRetentionSec=10day' >> '/etc/systemd/journald.conf'
systemctl restart systemd-journald

grep -qF "* soft nofile  1000000" /etc/security/limits.conf || echo "
* soft nofile  1000000
* hard nofile  1000000
* soft nproc   1000000
* hard nproc   1000000
* soft core    1000000
* hard core    1000000
* hard memlock unlimited
* soft memlock unlimited

root soft nofile  1000000
root hard nofile  1000000
root soft nproc   1000000
root hard nproc   1000000
root soft core    1000000
root hard core    1000000
root hard memlock unlimited
root soft memlock unlimited
" > /etc/security/limits.conf


cat > /etc/sysctl.d/99-tuning.conf << EOF
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216
net.ipv4.tcp_rmem = 4096 131072 16777216
net.ipv4.tcp_wmem = 4096 16384 16777216
net.ipv4.udp_rmem_min = 8192
net.ipv4.udp_wmem_min = 8192
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
net.ipv4.tcp_fin_timeout = 15
net.core.somaxconn = 4096
net.ipv4.tcp_max_syn_backlog = 8192
EOF

sysctl --system > /dev/null
sysctl net.ipv4.tcp_congestion_control net.core.default_qdisc

# Debian 13 起 /tmp 默认是内存盘(tmpfs)，残留文件会一直占内存；改回硬盘，下次重启后生效
if (. /etc/os-release && [ "$ID" = debian ] && [ "$VERSION_ID" = 13 ]); then
    systemctl mask tmp.mount
fi

[ -d ~/.ssh ] || (mkdir ~/.ssh && chmod 700 ~/.ssh)



