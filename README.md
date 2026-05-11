# Hermes Agent Docker Lab 安全安裝筆記

這個 repo 用來記錄如何在本機用 Docker 安裝與執行 **Hermes Agent**，並且把 agent 限制在一個比較安全的工作區中。

本設定適合：

- 本地實驗 Hermes Agent。
- 接自架或內網的 OpenAI-compatible 模型 endpoint，例如 Gemma4。
- 透過 Docker 限制 Hermes Agent 可讀寫的資料夾。
- 用 Dashboard 觀察 Hermes 狀態。
- 用 CLI 進行 coding agent、repo 閱讀、文件整理、debug、Mermaid 產生等任務。

本設定**不適合直接暴露到公開網路**。Dashboard 可能包含 API keys、provider config、session 資料，因此只建議在本機 `localhost` 使用。

---

## 目錄結構

建議工作目錄：

```bash
~/HermesQuokkaDock
```

建議結構：

```text
HermesQuokkaDock/
├── docker-compose.yml
├── hermes-agent/
├── hermes-data/
├── workspace/
├── hermes-start.sh
├── .gitignore
└── docs/
    ├── install-hermes-agent.md
    ├── docker-compose-security-notes.md
    └── troubleshooting.md
```

說明：

| 路徑 | 用途 |
|---|---|
| `hermes-agent/` | Hermes Agent 原始碼 repo |
| `hermes-data/` | Hermes 設定、skills、sessions、provider 設定 |
| `workspace/` | 給 Hermes Agent 讀寫的沙盒工作區 |
| `docker-compose.yml` | 安全化後的 Docker Compose 設定 |
| `hermes-start.sh` | 一鍵啟動 Dashboard，並可選擇是否開 CLI |
| `docs/` | 安裝、安全說明、疑難排解文件 |

---

## 安裝流程摘要

### 1. Clone Hermes Agent

```bash
cd ~
git clone https://github.com/ParrotLun/HermesQuokkaDock.git
cd ~/HermesQuokkaDock
mkdir -p hermes-data workspace
```

### 2. Build Docker image

```bash
cd ~/HermesQuokkaDock/hermes-agent
docker build -t hermes-agent:local .
```

### 3. 回到外層目錄

```bash
cd ~/HermesQuokkaDock
```

### 4. 準備 `docker-compose.yml`

請參考本 repo 的 `docker-compose.yml`。

主要特色：

- 不使用 `network_mode: host`。
- 使用 bridge network。
- Dashboard 只綁定主機的 `127.0.0.1:9119`。
- Hermes 只能讀寫 `./workspace` 與 `./hermes-data`。
- 不掛載整個 home directory。
- 不掛載 `/var/run/docker.sock`。
- 限制 CPU、RAM、PID 數量。
- `cap_drop: ALL`，只加回 Hermes UID/GID remap 所需 capabilities。

---

## 啟動 Dashboard

```bash
cd ~/HermesQuokkaDock
docker compose up -d dashboard
```

瀏覽器開：

```text
http://localhost:9119
```

查看狀態：

```bash
docker compose ps
```

查看 Dashboard log：

```bash
docker compose logs -f dashboard
```

---

## 啟動 Hermes CLI

```bash
cd ~/HermesQuokkaDock
docker compose run --rm hermes hermes
```

第一次設定 provider/model：

```bash
docker compose run --rm hermes hermes setup
```

`--rm` 的意思是 CLI container 結束後自動刪除，不會留下多餘的 stopped container。

注意：`--rm` 不會刪除 `hermes-data/` 或 `workspace/`，因為它們是 bind mount 到主機資料夾。

---

## 接 Gemma4 / OpenAI-compatible endpoint

你的 Gemma4 endpoint 範例：

```text
http://xxx.xxx.xxx.xxx:xxxx/v1
```

檢查模型列表：

```bash
curl http://xxx.xxx.xxx.xxx:xxxx/v1/models
```

在 container 裡測試：

```bash
docker compose run --rm hermes curl http://xxx.xxx.xxx.xxx:xxxx/v1/models
```

在 Hermes setup 中，如果沒有明確的 Custom/OpenAI-compatible 選項，可以先選：

```text
LM Studio
```

然後填：

```text
Base URL: http://xxx.xxx.xxx.xxx:xxxx/v1
Model: /v1/models 回傳的 id
API key: 若本地 server 不驗證，可填 dummy 或 none
```

---

## 關閉 Hermes

下班或不用時建議關掉：

```bash
cd ~/HermesQuokkaDock
docker compose down
```

這會移除：

- Dashboard container
- Compose network
- 其他 compose 管理的暫存容器

但會保留：

- `hermes-data/`
- `workspace/`
- `docker-compose.yml`
- `hermes-start.sh`

---

## 為什麼不用官方 compose 原版？

官方 compose 偏向方便啟動，但本地安全實驗時，我們希望更嚴格限制 Hermes Agent 能看到與能操作的東西。

| 項目 | 官方風格 | 本設定 |
|---|---|---|
| 網路 | 可能使用 `network_mode: host` | 使用 bridge network |
| Dashboard | 依 command 設定 | 只發布到 `127.0.0.1:9119` |
| 資料目錄 | 常見為 `~/.hermes` | 使用 `./hermes-data` |
| 工作區 | 依使用者掛載 | 只掛 `./workspace` |
| Docker socket | 不應掛載 | 明確不掛載 |
| Linux capabilities | 較少限制 | `cap_drop: ALL` 後只加必要 capabilities |
| 資源限制 | 不一定有 | 設定 CPU/RAM/PID 限制 |
| 下班關閉 | 手動 | 建議 `docker compose down` |

本設定的目的不是打造完美沙盒，而是降低 agent 意外接觸主機資料、網路服務與敏感權限的機率。

---

## 安全提醒

請避免：

- 把整個 `~/` 掛到 container。
- 把 `/var/run/docker.sock` 掛進 Hermes。
- 把 `.env`、SSH key、API key、憑證放進 `workspace/`。
- 把 Dashboard port 改成 `9119:9119`。
- 把 Dashboard 暴露到 LAN/WAN。
- 一開始就接 GitHub、Google Workspace、Notion、Slack、Telegram 等高權限帳號。

建議：

- 只把測試 repo 放進 `workspace/`。
- 所有重要命令先讓 Hermes 產生建議，再由你在 host 手動執行。
- 下班時執行 `docker compose down`。
- 長任務開新 session，不要無限 resume 舊 session。

---

## 常用命令速查

```bash
# 進入工作目錄
cd ~/HermesQuokkaDock

# 開 Dashboard
docker compose up -d dashboard

# 開 CLI
docker compose run --rm hermes hermes

# 第一次設定
docker compose run --rm hermes hermes setup

# 查看 dashboard log
docker compose logs -f dashboard

# 關閉全部
docker compose down

# 測試 Gemma4 endpoint
curl http://xxx.xxx.xxx.xxx:xxxx/v1/models

# 從 container 測試 Gemma4 endpoint
docker compose run --rm hermes curl http://xxx.xxx.xxx.xxx:xxxx/v1/models
```

---

## 建議的 Hermes 使用方式

Hermes Agent 比較適合當作「會使用工具的 agent 工作台」，而不是單純的 OpenWebUI 替代品。

適合任務：

- 閱讀 repo。
- 產生架構摘要。
- 產生 Mermaid flowchart。
- 根據 PRD/SDD/PLAN 建立開發計畫。
- 小範圍修改文件或程式。
- 跑測試與 debug。
- 累積 skills 與工作流。

不建議一開始就做：

- 掛整個 home。
- 讓 Hermes 操作 Docker socket。
- 讓 Hermes 直接操作正式 repo。
- 接入大量外部帳號與 token。
