# Hermes Agent Docker 安裝流程

本文記錄如何在本機建立 Hermes Agent Docker Lab。

---

## 1. 建立資料夾

```bash
mkdir -p ~/hermes-lab
cd ~/hermes-lab
```

---

## 2. Clone Hermes Agent

```bash
git clone https://github.com/NousResearch/hermes-agent.git
mkdir -p hermes-data workspace
```

---

## 3. Build Docker image

```bash
cd ~/hermes-lab/hermes-agent
docker build -t hermes-agent:local .
```

---

## 4. 準備 Docker Compose

把安全化後的 `docker-compose.yml` 放在：

```bash
~/hermes-lab/docker-compose.yml
```

確認目錄結構：

```bash
cd ~/hermes-lab
ls
```

應看到：

```text
docker-compose.yml  hermes-agent  hermes-data  workspace
```

---

## 5. 設定 UID/GID

先查看自己的 UID/GID：

```bash
id -u
id -g
```

將 `docker-compose.yml` 裡的值改成對應結果：

```yaml
HERMES_UID: 
HERMES_GID: 
```

---

## 6. 啟動 Dashboard

```bash
cd ~/hermes-lab
docker compose up -d dashboard
```

開瀏覽器：

```text
http://localhost:9119
```

查看 log：

```bash
docker compose logs -f dashboard
```

---

## 7. 啟動 Hermes CLI

第一次設定：

```bash
docker compose run --rm hermes hermes setup
```

日常使用：

```bash
docker compose run --rm hermes hermes
```

進入 container shell：

```bash
docker compose run --rm hermes bash
```

---

## 8. 設定 Gemma4 / OpenAI-compatible endpoint

範例 endpoint：

```text
http://xxx.xxx.xxx.xxx:xxxx/v1
```

檢查可用模型：

```bash
curl http://xxx.xxx.xxx.xxx:xxxx/v1/models
```

在 container 裡測：

```bash
docker compose run --rm hermes curl http://xxx.xxx.xxx.xxx:xxxx/v1/models
```

Hermes setup 時，如果沒有 Custom/OpenAI-compatible 選項，可以先選：

```text
LM Studio
```

填入：

```text
Base URL: http://xxx.xxx.xxx.xxx:xxxx/v1
Model: /v1/models 回傳的 id
API key: dummy 或 none，視你的 server 是否驗證
```

---

## 9. 關閉

```bash
cd ~/hermes-lab
docker compose down
```

這會關閉 container 和 network，但保留：

```text
hermes-data/
workspace/
```
