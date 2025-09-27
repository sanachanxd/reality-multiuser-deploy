

# 🚀 Reality 多用户一键部署脚本

> ✨  
> 支持多用户管理，

![GitHub release](https://img.shields.io/github/v/release/sanachanxd/reality-multiuser-deploy)
![GitHub stars](https://img.shields.io/github/stars/sanachanxd/reality-multiuser-deploy)
![GitHub license](https://img.shields.io/github/license/sanachanxd/reality-multiuser-deploy)

## ✨ 特色功能

- 🎯 **一键部署** - 三分钟搞定
- 👥 **多用户支持** - 最多100个用户，
- 🎨 **二维码生成** - 扫码即用，贼方便
- 📋 **DNS指导** - 可设置域名
- 💻 **完整管理** - 增删改查

## 🎮 快速开始

### 方法一：直接运行（推荐）

```bash
# 下载脚本
wget -O reality.sh https://raw.githubusercontent.com/sanachanxd/reality-multiuser-deploy/main/reality-deploy.sh

# 给权限并运行
chmod +x reality.sh
./reality.sh

#or 
bash <(curl -L https://raw.githubusercontent.com/sanachanxd/reality-multiuser-deploy/main/reality-deploy.sh)


📖 使用教程
🚀 首次部署
运行脚本后选择 1. 全新部署Reality多用户，然后：

端口选择 - 建议443（经典端口）
伪装域名 - 默认苹果官网就很棒
连接方式 - IP直连简单，域名连接更隐蔽
用户数量 - 想要几个就填几个
🌐 域名设置（如果选择域名连接）
脚本会自动显示超详细的DNS设置教程，包括：

Cloudflare设置步骤
腾讯云DNSPod操作
阿里云DNS配置
其他服务商通用方法


##👥 用户管理
<BASH>
# 查看所有用户
./reality.sh users
# 添加新用户
./reality.sh add-user
# 删除用户  
./reality.sh del-user


##📱 客户端配置
v2rayNG（安卓）
复制脚本生成的vless链接
打开v2rayNG
右上角 "+" → 从剪贴板导入
连接即可刷TikTok
v2rayN（Windows）
复制vless链接
右键托盘图标 → 添加服务器 → 从剪贴板导入
测试连接
其他客户端
支持所有兼容vless+reality的客户端，配置参数都在脚本输出里。

🛠️ 管理功能
脚本提供完整的管理菜单：

<TEXT>
1. 全新部署Reality多用户    # 首次安装用这个
2. 查看所有用户           # 用户列表和连接信息  
3. 添加用户              # 新增用户账号
4. 删除用户              # 移除不需要的用户
5. 查看配置信息          # 服务器详细配置
6. 重新生成密钥          # 刷新安全密钥
7. 服务管理              # 启动/停止/重启服务
8. 连接测试              # 检查服务状态
9. 完全卸载              # 彻底删除所有配置


🔧 配置文件位置
主配置: /root/reality-config.json
用户列表: /root/reality-users.json
客户端配置: /root/reality-clients/
服务配置: /usr/local/etc/xray/config.json


❓ 常见问题
Q: 连接不上怎么办？
A: 首先检查防火墙，然后确认VPS提供商的安全组设置，实在不行换个端口试试。

Q: TikTok刷不了？
A: 这个脚本专门优化过TikTok，如果还不行可能是客户端路由设置问题。

Q: 可以给朋友用吗？
A: 当然可以！最多支持100个用户，随便分享~

Q: 会被封吗？
A: Reality是目前最先进的协议，被发现的概率极低，但建议低调使用。

🆘 故障排除
服务无法启动
<BASH>
# 查看详细错误
journalctl -u xray -n 20
# 检查配置语法
/usr/local/bin/xray -test -config /usr/local/etc/xray/config.json
端口无法监听
<BASH>
# 检查端口占用
netstat -tlnp | grep :443
# 查看防火墙状态
ufw status
🤝 贡献
发现bug或者有好想法？欢迎提Issues或者PR！

让我们一起让这个脚本变得更好用~

📄 开源协议
MIT License - 随便用，但别忘了给个star哦 ⭐

💝 鸣谢

感谢所有测试小伙伴的耐心，特别是那位陪我调试6小时的大佬！

⚠️ 免责声明: 本工具仅供学习交流使用，请遵守当地法律法规。使用本工具所产生的任何后果由使用者自行承担。