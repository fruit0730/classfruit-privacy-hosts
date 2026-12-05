# ClassFruit 隐私 Hosts

小米 / Redmi（MIUI / HyperOS）的 systemless hosts 模块：屏蔽云控、遥测、反诈/风控上报与运营商终端管理遥测，并内置 WebUI 管理自定义域名。

主页：<https://classfruit.cn>

## 特性

- 47 个内置域名：小米遥测/埋点、广告与云控配置、反诈/风控/信通院上报、运营商 DM 遥测、安装器上报/云扫描、安全中心云控
- 每个域名同时写入 IPv4（`127.0.0.1`）与 IPv6（`::1`），防止应用走 IPv6 绕过
- WebUI：添加 / 移除自定义域名，保存后直接改写已挂载的 hosts 文件，即时生效
- 自定义域名持久化到 `/data/adb/classfruit_hosts/custom.txt`，模块升级不丢
- 无后台进程、无 VPN、无轮询，运行时零开销
- 兼容 KernelSU 的 metamodule 架构：未安装 meta-overlayfs 时由 `post-fs-data.sh` 直接 bind，不需要额外元模块
- Magisk / KernelSU / SukiSU 通用

## 安装

1. 从 [Releases](https://github.com/fruit0730/classfruit-privacy-hosts/releases) 下载 `classfruit-privacy-hosts-v2.0.1.zip`
2. 在 KernelSU / SukiSU / Magisk 管理器中安装
3. 重启手机

安装后 `/system/etc/hosts` 由模块接管；卸载模块并重启即可完全恢复。

## WebUI

在模块列表中点击 **WebUI**：

- 查看内置 / 自定义 / 合计拦截数量与挂载状态
- 输入域名（自动去掉 `http://`、路径、端口）后添加
- 在列表中点“移除”删除单个域名
- 清空全部自定义域名

等价的命令行操作：

```sh
su -c 'sh /data/adb/modules/classfruit_privacy_hosts/ctl.sh status'
su -c 'sh /data/adb/modules/classfruit_privacy_hosts/ctl.sh add ads.example.com'
su -c 'sh /data/adb/modules/classfruit_privacy_hosts/ctl.sh remove ads.example.com'
```

## 已拦截范围

| 分类 | 代表域名 |
| --- | --- |
| 小米遥测/埋点 | `data.mistat.xiaomi.com`、`tracking.miui.com`、`event-log.cnbj1.mi-fds.com` |
| 广告/云控配置 | `ad.xiaomi.com`、`sdkconfig.ad.xiaomi.com`、`monitor-check.ad.xiaomi.com` |
| 反诈/风控/监控 | `fraud-detection.engine.miui.com`、`flash.sec.miui.com`、`detection-aigc.engine.miui.com`、`eps.caict.ac.cn` |
| 运营商遥测 | `dm.wo.com.cn`、`fxltsbl.com`、`zzhc.vnet.cn` |
| 安装上报/云扫描 | `api.installer.xiaomi.com`、`virus-engine.sec.miui.com`、AVL 系 |
| 安全中心云控 | `api.sec.miui.com`、`api.miui.security.xiaomi.com` |

完整列表见 [`base.hosts`](base.hosts)。

## 已知取舍

- 安全中心云扫描、病毒库、骚扰拦截库不再更新
- NFC 门禁名单拉取、紧急报警辅助、AI 通话防诈云端检测失效（110/120 通话本身不受影响）
- 小米云服务、推送、OTA 默认放行，可在 `base.hosts` 末尾按注释自行启用
- hosts 只拦域名解析：自带 HTTPDNS / DoH / 硬编码 IP 的应用仍可能绕过；不保证全链路隐身
- 本机采集组件（如 `com.miui.guardprovider`）仍会在本地工作，本模块只切断其上传

## 构建

需要 Python 3：

```sh
python3 build.py
```

输出 `dist/classfruit-privacy-hosts-v2.0.1.zip`。

## 卸载

- 在 KernelSU / SukiSU / Magisk 管理器中禁用或卸载模块
- 或执行：`su -c '/data/adb/ksud module uninstall classfruit_privacy_hosts'`
- 重启手机

## License

[MIT](LICENSE) © 2026 ClassFruit
