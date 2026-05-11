# Docker Compose 安全化說明

本文說明本 repo 為什麼修改 Hermes Agent 的 Docker Compose，以及各項設定的安全意義。

---

## 設計目標

本設定的目標不是打造完美隔離，而是讓 Hermes Agent 在本地實驗時：

- 不直接使用 host network。
- 不掛載整個 home directory。
- 不掛載 Docker socket。
- 只能讀寫指定的 `workspace/`。
- Dashboard 僅限本機 `localhost` 存取。
- 限制 container 的 CPU、RAM、PID 數量。
- 限制 Linux capabilities。

---

## 網路：不用 host network

官方 compose 可能使用：

```yaml
network_mode: host
```

本設定改成：

```yaml
networks:
  - hermes-net
```

並定義：

```yaml
networks:
  hermes-net:
    driver: bridge
```

優點：

- Container 不直接共享 host network namespace。
- 可以明確控制哪些 port 被發布到主機。

---

## Dashboard 只綁 localhost

Dashboard command：

```yaml
command: ["dashboard", "--host", "0.0.0.0", "--no-open", "--port", "9119", "--insecure"]
```

Docker port binding：

```yaml
ports:
  - "127.0.0.1:9119:9119"
```

為什麼需要 `--insecure`：

Hermes Dashboard 會拒絕直接 bind `0.0.0.0`，因為 Dashboard 可能暴露 API keys 和 config。Docker bridge 模式下，container 內必須聽 `0.0.0.0`，host 才能透過 port mapping 連進來。

安全關鍵在於：

```yaml
ports:
  - "127.0.0.1:9119:9119"
```

這代表主機只在 localhost 暴露 port。

不要改成：

```yaml
ports:
  - "9119:9119"
```

也不要改成：

```yaml
ports:
  - "0.0.0.0:9119:9119"
```

---

## Volume：只掛必要資料夾

本設定：

```yaml
volumes:
  - ./hermes-data:/opt/data
  - ./workspace:/workspace
```

`hermes-data/` 用於：

- Hermes config
- skills
- sessions
- provider 設定

`workspace/` 用於：

- 給 Hermes Agent 讀寫的測試專案
- coding agent 實驗
- 文件產生

不要掛：

```yaml
- ~/:/workspace
- /:/host
- ~/.ssh:/root/.ssh
- /var/run/docker.sock:/var/run/docker.sock
```

---

## Docker socket：不要掛

不要加入：

```yaml
volumes:
  - /var/run/docker.sock:/var/run/docker.sock
```

原因：

- 掛 Docker socket 幾乎等同讓 container 控制 host Docker。
- Agent 可以建立新 container，掛載 host `/`，進而讀寫主機資料。
- 這會破壞目前的安全邊界。

建議工作流：

- 讓 Hermes 分析 Dockerfile / docker-compose.yml。
- 讓 Hermes 產生建議指令。
- 由使用者在 host 手動執行 Docker 指令。

---

## Linux capabilities

本設定先移除全部 capabilities：

```yaml
cap_drop:
  - ALL
```

再加回 Hermes entrypoint 做 UID/GID remap 所需能力：

```yaml
cap_add:
  - CHOWN
  - SETUID
  - SETGID
  - DAC_OVERRIDE
  - FOWNER
```

原因：

Hermes image 啟動時會根據 `HERMES_UID` / `HERMES_GID` 調整內部 `hermes` 使用者，並使用 gosu 降權執行。

如果完全 `cap_drop: ALL`，可能出現：

```text
error: failed switching to 'hermes': operation not permitted
```

或：

```text
usermod: Failed to change ownership of the home directory
```

---

## no-new-privileges

```yaml
security_opt:
  - no-new-privileges:true
```

這可以避免 container 內的程序透過 setuid 或類似機制取得更多權限。

---

## 資源限制

Hermes CLI：

```yaml
mem_limit: 6g
cpus: "4.0"
pids_limit: 512
```

Dashboard：

```yaml
mem_limit: 1g
cpus: "1.0"
pids_limit: 256
```

用途：

- 避免 agent 或工具失控吃光主機資源。
- 限制 process 數量，避免 fork bomb 類型問題。

---

## 下班關閉

建議不用時關掉：

```bash
docker compose down
```

這會移除 container 和 compose network，但保留 `hermes-data/` 與 `workspace/`。
