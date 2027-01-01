# 新年快乐模板

一个「璃月港 · 海灯夜」主题的跨年互动 H5 模板，包含：

- 单文件 HTML 页面：信封开场 → 许愿池 → 灯谜与祝福信 → 给自己的新年愿望 → 烟花结尾；
- 文案同步工具：通过 Markdown 文档集中修改页面文案，再写回 HTML。
- Go 后台服务：在浏览器访问时返回 HTML，同时接收页面静默上报的访问事件日志；

使用时可以按照后续说明部署至服务器并通过访问服务器展示，也可以直接通过各自的手段让html文件出现在他/她的设备中直接打开该文件
## 目录结构

```text
新年快乐模板/
├─ main.go                   # Go 源码
├─ go.mod / go.sum
├─ happynewyear.html         # 页面文件（可以重命名为任意 .html）
├─ docs/                     # 文案与配置文档
│  ├─ 场景1.md
│  ├─ 场景2.md
│  ├─ 场景3.md
│  └─ 上报配置.md
├─ tools/                    # 文案同步脚本
│  ├─ sync-text.bat
│  └─ sync-text.ps1
└─ log/                      # 运行时日志目录
```

## 后台服务

### 运行规则

- 服务启动时只扫描**运行目录根目录**下直接存放的 `.html` 文件，不限制文件名，不区分扩展名大小写，不递归子目录；
- 只能有**一个** `.html` 文件：
  - 没有 `.html`：启动失败并记录 fatal 日志；
  - 多于一个 `.html`：启动失败并在日志中列出冲突文件；
- 运行期间如果根目录出现多个 `.html`，页面请求会返回 500，删除多余文件后自动恢复；
- 每次请求都会重新读取 HTML 文件，更新 HTML 后无需重启服务。

### 启动
先[编译](#编译)为对应平台的可执行文件，或者直接`go run main.go`(确保有Go 1.27+的环境)

默认监听 `80` 端口，可通过环境变量修改：

```bash
LISTEN_ADDR=:8080 ./main
```

启动后浏览器访问：

```text
http://服务器IP/
```

无需 HTTPS，手机浏览器或微信内置浏览器打开链接即可；如微信内提示拦截，可复制链接到 Safari / Chrome 打开。

### 路由与日志

- `GET /`：返回运行目录下的唯一 HTML 文件，带 `Cache-Control: no-store`；
- `POST /`：接收事件上报，写入 `./log/output.log`；
- `GET /favicon.ico`：返回 204；
- `OPTIONS`：返回 204 及跨域响应头；
- 上报字段固定为：

```json
{
  "trace_id": "页面加载时生成的 UUID",
  "operator": "中文事件描述",
  "dwell_ms": "距离上一条事件的毫秒数字符串"
}
```

## 修改文案

1. 编辑 `docs/` 下的 Markdown 文件；
2. 运行同步脚本（Windows）：

```text
tools\sync-text.bat
```

脚本会读取 `docs/*.md`，自动定位根目录下唯一的 `.html` 文件（任意文件名，不递归子目录；没有或存在多个 `.html` 时都会报错并停止），更新其中的 `scene-texts` 数据块和上报配置行。

部署时只需把更新后的 `.html` 重新上传覆盖服务器目录下的 HTML 文件即可，无需重新编译后台服务。

> 注意：`tools/sync-text.ps1` 需要保持 UTF-8 BOM；`docs` 中的章节标题不要随意改名，脚本按标题匹配字段。

## 上报地址配置

`docs/上报配置.md` 中的 `## 目标IP`：

- 留空（默认）：页面通过 `http/https` 打开时自动向**同源地址**（`/`）上报；本地 `file://` 打开时默认上报到 `http://127.0.0.1:8080/`；
- 填写 IP 或域名：同步后强制上报到 `http://<目标IP>:8080/`，可用于本地或单独的日志服务。

## 编译
请确保有`Go 1.27.4+`环境

```bash
# Linux amd64
GOOS=linux GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o main .

# Linux arm64
GOOS=linux GOARCH=arm64 CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o main .
```

确保运行目录下存在可写的 `log/` 目录。
