# Kibana 7.17.29 — CVE-2026-111497 (Brotli) 修補驗證報告

本文件記錄自訂 Kibana 映像檔針對 **CVE-2026-111497**（Brotli 解碼器越界寫入，CWE-787）自行重新編譯 Node.js 內建 Brotli 函式庫之建置參數、驗證輸出與弱點掃描豁免佐證資訊。

---

## 1. 建置摘要

| 項目 | 數值 |
| --- | --- |
| 建置時間 | `2026-12-20T19:28:14+08:00`（`2026-12-20T11:28:14Z`） |
| 目標映像檔（本地建置） | `kibana:7.17.29-brotli-1.1.1` |
| CI 推送命名規則（GHCR） | `ghcr.io/<owner>/containers/kibana:YYYYMMDD-<sha>`（依 `.github/workflows/container-build.yaml`） |
| 目標映像檔 ID | `sha256:c574dd9c0efc8f01604c86eb1bd9f3f20f05c2bb529dc8c1ade428025b5b41a9` |
| 映像檔大小 | `1.56GB`（基底 `docker.elastic.co/kibana/kibana:7.17.29` 為 `1.42GB`；壓縮 layer 總計 `416561151` bytes） |
| 基底映像檔 | `docker.elastic.co/kibana/kibana:7.17.29` |
| 基底映像檔 Digest | `docker.elastic.co/kibana/kibana@sha256:7260d867c2513154817d1709bdb17e8bc6bfe5e00c85e10556d2be0f71309bcf` |
| 目標架構 / 作業系統 | `linux/amd64`（Ubuntu 20.04.6 LTS `focal`） |
| 建置環境（Builder Stage） | `ubuntu:20.04` + 原生 `gcc-10` / `g++-10`（`libstdc++6` `10.5.0-1ubuntu1~20.04` / `libc6` `2.31-0ubuntu9.18`，glibc `2.31`） |
| Node.js 原始碼版本 | `v20.19.2`（`node-v20.19.2.tar.xz`，SHA256 `4a7ff611d5180f4e420204fa6f22f9f9deb2ac5e98619dd9a4de87edf5b03b6e`，建置時以 `SHASUMS256.txt` 驗證） |
| 修補 Brotli 版本 | Google Brotli `v1.1.1`（僅替換 `deps/brotli/c`，保留 Node.js `deps/brotli/brotli.gyp`） |
| 編譯耗時 | 約 46m43s（`builder 7/7` 約 2713.6s，自動依 RAM 上限使用 `-j4`） |
| 預設執行使用者 | `kibana`（`uid=1000(kibana) gid=1000(kibana) groups=1000(kibana),0(root)`） |
| 建置用 Ubuntu Mirror | `http://free.nchc.org.tw/ubuntu`（可透過 `UBUNTU_MIRROR` build arg 覆寫） |

---

## 2. 基線盤點差異說明

依動態盤點護欄，建置前實際檢視 `docker.elastic.co/kibana/kibana:7.17.29` 後確認以下差異：

1. **實際 Node.js 與 Brotli 版本**：PRD 草案以 Node.js `16.x` / Brotli `1.0.9` 作為範例，但 `kibana:7.17.29` 實際內建 **`Node.js 20.19.2`** 與靜態連結之 **`Brotli 1.1.0`**（`node_shared_brotli: false`）。
2. **漏洞影響確認**：Google Brotli 受 CVE-2026-111497 影響之版本範圍為 `1.0.3` 至 `1.2.0`，因此 `1.1.0` 同樣受影響；1.1.x 分支的最小官方安全修補版本為 **`1.1.1`**。
3. **Brotli `v1.1.0` → `v1.1.1` 差異最小化**：比對 `google/brotli` 上游 `v1.1.0...v1.1.1`，僅修改 4 個檔案（`CHANGELOG.md`、`c/common/version.h`、`c/dec/decode.c`、`c/include/brotli/decode.h`），無新增或移除 `.c` 檔，因此無須更動 `deps/brotli/brotli.gyp`。
4. **Kibana 版本檢查鎖定**：`/usr/share/kibana/src/setup_node_env/node_version_validator.js` 嚴格檢查 `process.version === 'v' + pkg.engines.node`（`v20.19.2`），因此必須維持 Node.js `20.19.2`，僅抽換靜態連結的 Brotli 原始碼。
5. **編譯器 ABI 相容性**：Node.js `v20.19.2` 需要 `g++ >= 10.1.0`；採用 Ubuntu 20.04 官方套件 `gcc-10` / `g++-10`，確保與 Kibana 執行期映像檔之 `libc6`（glibc `2.31`）與 `libstdc++6`（最高 `GLIBCXX_3.4.28`）完全相容。

---

## 3. 修補前後驗證比對

### 3.1 `process.versions` 欄位比對

| 欄位 | 修補前（`kibana:7.17.29`） | 修補後（`kibana:7.17.29-brotli-1.1.1`） | 狀態 |
| --- | --- | --- | --- |
| `node` | `20.19.2` | `20.19.2` | 一致 |
| `brotli` | **`1.1.0`**（受影響） | **`1.1.1`**（已修補） | 已升級 |
| `arch` | `x64` | `x64` | 一致 |
| `modules` | `115` | `115` | 一致 |
| `v8` | `11.3.244.8-node.26` | `11.3.244.8-node.26` | 一致 |
| `openssl` | `3.0.15+quic` | `3.0.15+quic` | 一致 |
| `icu` | `76.1` | `76.1` | 一致 |
| `zlib` | `1.3.0.1-motley-82a5fec` | `1.3.0.1-motley-82a5fec` | 一致 |

#### 修補前原始輸出

```text
{
  node: '20.19.2',
  brotli: '1.1.0',
  arch: 'x64',
  modules: '115',
  v8: '11.3.244.8-node.26',
  openssl: '3.0.15+quic',
  icu: '76.1',
  zlib: '1.3.0.1-motley-82a5fec'
}
```

#### 修補後原始輸出

```text
{
  node: '20.19.2',
  brotli: '1.1.1',
  arch: 'x64',
  modules: '115',
  v8: '11.3.244.8-node.26',
  openssl: '3.0.15+quic',
  icu: '76.1',
  zlib: '1.3.0.1-motley-82a5fec'
}
```

### 3.2 `./kibana/verify.sh` 完整驗證輸出

```text
=== Verifying kibana:7.17.29-brotli-1.1.1 ===
Expected: Kibana=7.17.29, Node=20.19.2, Brotli=1.1.1

--- [1/5] Node & Brotli version check ---
{
  node: '20.19.2',
  brotli: '1.1.1',
  arch: 'x64',
  modules: '115',
  v8: '11.3.244.8-node.26',
  openssl: '3.0.15+quic',
  icu: '76.1'
}
PASS: version check OK

--- [2/5] Dynamic linking & zlib Brotli functional check ---
	linux-vdso.so.1 (0x00007ac5b7edf000)
	libdl.so.2 => /lib/x86_64-linux-gnu/libdl.so.2 (0x00007ac5b29e8000)
	libstdc++.so.6 => /lib/x86_64-linux-gnu/libstdc++.so.6 (0x00007ac5b2806000)
	libm.so.6 => /lib/x86_64-linux-gnu/libm.so.6 (0x00007ac5b26b7000)
	libgcc_s.so.1 => /lib/x86_64-linux-gnu/libgcc_s.so.1 (0x00007ac5b269c000)
	libpthread.so.0 => /lib/x86_64-linux-gnu/libpthread.so.0 (0x00007ac5b2679000)
	libc.so.6 => /lib/x86_64-linux-gnu/libc.so.6 (0x00007ac5b2487000)
	/lib64/ld-linux-x86-64.so.2 (0x00007ac5b7ee1000)
PASS: ldd check OK (no missing libraries)
zlib brotli OK

--- [3/5] File permissions, ownership & runtime user check ---
Default container user: kibana
-rwxr-xr-x 1 kibana root 101579744 Dec 20 11:28 /usr/share/kibana/node/bin/node
stat: -rwxr-xr-x kibana:root
PASS: permissions, ownership & user check OK

--- [4/5] Build toolchain absence check ---
PASS: no build tools found in final image

--- [5/5] Kibana compatibility smoke test ---
PASS: node_version_validator.js exited 0
kibana --version: Kibana is currently running with legacy OpenSSL providers enabled! For details and instructions on how to disable see https://www.elastic.co/guide/en/kibana/7.17/production.html#openssl-legacy-provider
7.17.29
PASS: kibana --version check OK
INFO: Skipping live /api/status smoke test (ELASTICSEARCH_HOSTS is unset).

=== All checks PASSED for kibana:7.17.29-brotli-1.1.1 ===
```

> **備註**：本驗證環境未提供測試用 Elasticsearch，因此即時 `/api/status` 冒煙測試未執行。可於具備 ES 之環境執行 `ELASTICSEARCH_HOSTS=http://<es-host>:9200 ./kibana/verify.sh` 補測。

---

## 4. 弱點掃描器豁免 / False Positive 說明

### 4.1 為什麼弱點掃描器仍可能回報 CVE-2026-111497？

Trivy、Grype、Nessus 等弱點掃描器通常依據以下中繼資料比對 CVE：

- **Kibana 版本字串**（`7.17.29`）：位於官方修補線（`8.19.24+` / `9.4.9+` / `9.5.6+`）之外，因為 7.17 已 EOL。
- **Node.js 版本字串**（`20.19.2`）：此自訂 binary 保留了與 Kibana 相容的 `20.19.2` 版本字串，掃描器無法單從版本字串辨識內部靜態連結的 Brotli 原始碼已替換為 `1.1.1`。

因此，掃描器若持續針對 Node.js 內建 Brotli 通報 CVE-2026-111497，屬於已知的 **False Positive**，可檢附本報告與下列稽核指令輸出申請風險豁免。

### 4.2 關於 OS 層 `libbrotli1` 套件的額外說明

基底映像檔 Ubuntu 20.04 另安裝有系統套件：

```text
ii  libbrotli1:amd64  1.0.7-6ubuntu0.1  library implementing brotli encoder and decoder (shared libraries)
```

經上述 `ldd /usr/share/kibana/node/bin/node` 驗證輸出確認，Kibana 執行期使用的 Node.js binary **完全未動態連結系統 `libbrotli1`**（僅連結 `libdl.so.2`、`libstdc++.so.6`、`libm.so.6`、`libgcc_s.so.1`、`libpthread.so.0`、`libc.so.6`）。若掃描器額外通報 OS 層 `libbrotli1` 弱點，請於豁免單中區分為獨立項目評估。

### 4.3 稽核人員獨立驗證指令

可對已部署容器或映像檔直接執行以下指令覆核：

```bash
docker run --rm --entrypoint /usr/share/kibana/node/bin/node \
  kibana:7.17.29-brotli-1.1.1 \
  -p "({ node: process.versions.node, brotli: process.versions.brotli })"
```

預期輸出：

```text
{ node: '20.19.2', brotli: '1.1.1' }
```

---

## 5. 維運加固與後續追蹤建議

- **Kibana 設定加固**：即便已完成修補，仍建議於 `kibana.yml` 設定 `xpack.actions.allowedHosts` 限制 Outbound Connector 連線目標，並維持 `xpack.actions.ssl.verificationMode: full`。
- **周邊元件盤點**：若叢集前端或 Service Mesh 使用 Istio / Envoy，請另案確認其內建 Brotli 函式庫是否已升級至修補版本。
- **長期規劃**：Kibana 7.17.29 已於 2026-01-15 EOL，本映像檔僅針對 CVE-2026-111497 之 Brotli 解碼器提供緩解；仍建議規劃跨版升級至官方持續支援之 Kibana 8.19.24+ 或 9.x。
