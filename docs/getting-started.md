# SwanBoard 开发入门指南

这份文档面向第一次参与本项目的开发者，说明如何安装依赖、启动开发环境、用 SwanLab SDK 生成测试数据、运行检查以及打包。

## 1. 准备工作

需要以下工具：

| 工具 | 版本 | 用途 |
|---|---|---|
| Git | 任意较新版本 | 获取代码 |
| Node.js | 24.22.1 | 运行前端工具 |
| pnpm | 12.23.0 | 安装前端依赖 |
| uv | 任意较新版本 | 管理 Python、依赖和构建 |

Python 不需要手动安装。项目的 `.python-version` 指定了 Python 3.11，`uv` 会按需下载和使用。

### 安装 Node.js

如果使用 nvm：

```bash
nvm use
```

仓库根目录的 `.nvmrc` 已指定 Node.js 24.22.1。如果你使用其他版本管理工具，请安装对应版本。

### 安装 pnpm

Node.js 自带 Corepack，可以直接启用项目指定的 pnpm：

```bash
corepack enable
corepack prepare pnpm@12.23.0 --activate
```

也可以手动安装：

```bash
npm install -g pnpm@12.23.0
```

### 安装 uv

参考 [uv 官方安装文档](https://docs.astral.sh/uv/getting-started/installation/) 安装。安装完成后确认：

```bash
uv --version
```

## 2. 第一次安装依赖

获取代码后，在项目根目录执行：

```bash
make sync
```

这个命令会做两件事：

1. `uv sync --frozen`：创建 Python 虚拟环境并安装后端依赖。
2. `pnpm install --frozen-lockfile`：安装前端依赖。

如果你没有 `make`，可以手动执行：

```bash
uv sync --frozen
pnpm install --frozen-lockfile
```

### 构建前端页面

后端启动时会读取 `swanboard/template/` 中的前端静态文件。这个目录是构建产物，不提交到 Git，所以第一次开发前需要构建一次：

```bash
pnpm run build.release
```

之后修改前端代码时，可以按第 4 节的开发模式启动，不一定每次都要重新构建。

## 3. 项目结构

| 目录 | 内容 |
|---|---|
| `swanboard/` | Python 后端，使用 FastAPI 和 SQLite |
| `vue/` | Vue 前端 |
| `test/` | 后端测试和开发服务器入口 |
| `docs/` | 项目文档 |
| `dist/` | Python 构建产物，不提交到 Git |

## 4. 启动开发环境

开发时通常需要同时启动后端和前端。

### 4.1 准备测试数据

Dashboard 本身不产生训练数据，需要先有一份 `swanlog/`。最方便的方式是用 SwanLab SDK 的本地模式生成。

下面用 `$SWANLAB_SDK` 表示 SwanLab SDK 源码的实际路径。请先设置：

```bash
export SWANLAB_SDK=/path/to/SwanLab
```

先在 SDK 仓库安装依赖：

```bash
cd "$SWANLAB_SDK"
uv sync --all-extras
```

回到本项目根目录，创建一个临时脚本：

```bash
cat > /tmp/swanlab_demo.py <<'PY'
import swanlab

run = swanlab.init(
    mode="local",
    project="demo",
    experiment_name="local-test",
)

for step in range(20):
    run.log(
        {
            "loss": 1 / (step + 1),
            "acc": step / 20,
        },
        step=step,
    )

run.finish()
PY
```

使用 SDK 的 Python 环境运行这个脚本，同时让 SDK 使用当前项目的 Dashboard 代码：

```bash
SWANLAB_SKIP_SWANBOARD_VERSION_CHECK=1 \
PYTHONPATH="$(pwd)" \
"$SWANLAB_SDK/.venv/bin/python" /tmp/swanlab_demo.py
```

执行完成后，本项目根目录会出现 `swanlog/`，里面包含一条本地实验记录。

说明：

- `PYTHONPATH="$(pwd)"` 让 SDK 使用当前目录中的 Dashboard 源码，而不是它在安装时自带的 Dashboard 版本。
- `SWANLAB_SKIP_SWANBOARD_VERSION_CHECK=1` 用于跳过版本号严格匹配检查。SDK 当前固定校验一个已发布版本，而本地开发版本可能不同，这是正常现象。
- 示例脚本使用 `mode="local"`，因此不需要额外执行 `swanlab local` 命令。

### 4.2 启动后端

在项目根目录执行：

```bash
uv run python test/start_server.py
```

后端会监听：

```text
http://127.0.0.1:6092
```

开发服务器带自动重载。它默认读取项目根目录的 `swanlog/`，所以请先完成 4.1 节。

### 4.3 启动前端

另开一个终端，在项目根目录执行：

```bash
pnpm dev
```

前端开发服务器会监听：

```text
http://127.0.0.1:5175
```

前端开发服务器已通过 `vue/.env.development` 配置了代理：

```dotenv
VITE_SERVER_PROXY="http://127.0.0.1:6092"
```

因此前端请求 `/api/...` 时会转发到后端。打开 `http://127.0.0.1:5175` 即可查看页面。

### 4.4 使用 `swanlab watch` 启动完整看板

如果希望走和正式使用一致的启动方式，可以用 SDK 的 `swanlab watch` 命令：

```bash
SWANLAB_SKIP_SWANBOARD_VERSION_CHECK=1 \
PYTHONPATH="$(pwd)" \
"$SWANLAB_SDK/.venv/bin/swanlab" watch ./swanlog \
  --host 127.0.0.1 \
  --port 6092
```

浏览器打开 `http://127.0.0.1:6092`。

这条命令同样使用当前项目的 Dashboard 源码，而不是 SDK 安装目录中的旧版本。

## 5. 代码检查与格式化

项目统一使用以下命令：

```bash
make format      # 格式化 Python 和前端代码
make lint        # 运行 Ruff 和 Biome 检查
make typecheck   # 运行 basedpyright 类型检查
make check       # 运行全部检查
```

说明：

- Python 代码使用 Ruff 格式化和检查。
- 前端代码使用 Biome 格式化和检查。
- 类型检查使用 basedpyright，同时它也是编辑器中的类型语言服务。
- `make typecheck` 当前会显示一些历史类型问题的 warning，但错误数量为 0。刚开始开发时不需要处理全部 warning。

## 6. 运行测试

### 前端测试

```bash
pnpm exec vitest run
```

### 后端测试

```bash
uv run pytest test/unit
```

当前仓库有两个已知的测试遗留问题：

1. 前端有 2 个 `formatNumber2SN` 用例的期望值与当前实现不一致。
2. 后端测试仍然引用已经移除的 `swanlab.env` 模块，因此测试会在导入阶段失败。

这两个问题不是新环境配置造成的。修复前，建议先用 `make check` 和手动页面验证确认改动。

## 7. 打包 Python 包

在项目根目录执行：

```bash
VERSION=0.2.0dev make build
```

产物会生成在 `dist/`：

```text
dist/swanboard-0.2.0.dev0-py3-none-any.whl
dist/swanboard-0.2.0.dev0.tar.gz
```

构建过程会先打包前端，再调用 `uv build` 生成 Python 包。

## 8. 常见问题

### 启动后端时报 `StaticFiles` 目录不存在

先执行：

```bash
pnpm run build.release
```

### 启动时报找不到 `runs.swanlab` 或 `connect()` 失败

说明项目根目录还没有 `swanlog/`。请按 4.1 节生成测试数据。

### 出现 SwanBoard 版本不匹配

本地开发时使用：

```bash
export SWANLAB_SKIP_SWANBOARD_VERSION_CHECK=1
```

### 端口被占用

后端或前端端口被占用时，先关闭占用端口的进程，或在启动命令中换成其他端口。

### 类型检查有很多 warning

当前属于正常情况。`make typecheck` 的退出码为 0 即可，历史类型问题会在后续逐步处理。

## 9. 常用命令速查

| 目的 | 命令 |
|---|---|
| 安装依赖 | `make sync` |
| 构建前端模板 | `pnpm run build.release` |
| 启动后端 | `uv run python test/start_server.py` |
| 启动前端 | `pnpm dev` |
| 生成测试数据 | 按 4.1 节运行 `swanlab_demo.py` |
| 格式化 | `make format` |
| 静态检查 | `make lint` |
| 类型检查 | `make typecheck` |
| 全部检查 | `make check` |
| 打包 | `VERSION=0.2.0dev make build` |
