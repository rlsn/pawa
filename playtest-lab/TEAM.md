# PAWA 试玩后台

后台只在管理员自己的电脑上运行，没有网址、账号或分享链接。房间服务器只写记录文件，不对外提供读取。后台每 60 秒经 SSH 取回新内容。

## 启动

在仓库根目录用 Node.js 22 或更高版本运行，然后打开 <http://localhost:18688/labs/>。

```sh
node playtest-lab/serve.cjs
```

第一次使用前写好 `tools-local/lab/ssh.json`。这个文件夹不进仓库，私钥和登录名不要提交。

```json
{"to": "用户@主机", "key": "~/.ssh/私钥文件"}
```

服务器上的登录只需认识两个请求 `lab` 和 `lab <编号>:<起点> …`，格式写在 [pull.cjs](pull.cjs) 开头。请用只允许固定命令的密钥，不要给它完整的命令行。没有这个文件时，后台只显示本机已有的记录。服务器连不上时，已取回的记录照常可看，页面右上方会写明原因。

## 一次联机复盘

1. 在[游戏](https://pawa.dev/)建联机房，保持「游玩统计」开启。看到采集提示后按 F6 标记爽点，F7 标挫败，F8 标成型，F9 标配合，F10 标想换却没换，F4 标发现组合。关闭统计、浏览器禁止跟踪或全局隐私控制会停采。原生包需传入 `--playtest` 用户参数或 `PAWA_PLAYTEST=1`。离线与练习场不采集。
2. 在后台点「同步」，到「全部历史」按北京时间、版本或编号找到对局。换世界、席位复用、恢复采集会分段。席位仅在段内有意义。
3. 先核对采集覆盖，再看首领战、双手和体验标记。「日报与 AI」支持按日复查和跨页汇总。

模块名称取自本仓库的 `catalog.js`。模块有增减后，用 Godot 无界面执行 `res://tools/lab_catalog.tscn` 更新它，否则新记录显示为未知模块。

## 让 AI 直接读取

后台运行时，在仓库根目录执行：

```sh
node playtest-lab/ai.cjs history --limit 5
node playtest-lab/ai.cjs summary --recent 10
node playtest-lab/ai.cjs daily --date 2027-01-02
node playtest-lab/ai.cjs run --id 场次编号 --player 0 --minute 5 --span 5
node playtest-lab/ai.cjs changes --version 0.24.0
```

支持 MCP 的客户端用 `node <仓库路径>/playtest-lab/ai.cjs mcp`，通过标准输入输出连接。工具只读。后台不在默认端口时设置 `PAWA_LAB_PORT`。

## 保存在哪里

- `tools-local/lab/records/`：从服务器取回的记录，只增不减。服务器端不会被改动或清理。
- `tools-local/lab/team-*.json`：你写的标记、问卷、实验、数值改动。只在这台电脑上，不会同步给别人。
- `tools-local/lab/backups/`：每天 00:10（北京时间）后的本机快照。用 `node playtest-lab/analytics.cjs verify 备份目录 快照编号` 校验，用 `restore 备份目录 快照编号 全新目录` 恢复到空白位置。

## 用本机的房间服务器调试

给房间服务器和后台设置同一个 `PAWA_LAB_DIR`，后台便直接读取该文件夹，不连 SSH。该文件夹须在网页目录之外。

## 测试

```sh
node server/test.js
node --test server/playtest-test.js playtest-lab/*-test.cjs
node playtest-lab/test.mjs
```
