# PAWA 团队后台

## 免登录查看

管理员在「账号与协作」中点「生成查看链接」，确认后点「复制团队查看链接」，把完整链接私下发给开发组。任何拿到链接的人都可以查看普通房、测试房的匿名历史、复盘、汇总和日报。只发到团队内部，不要贴到公开的项目页面。

在任意电脑打开这个链接即可查看。后台会从地址栏移除邀请信息。转发某场复盘时，请用「复制团队查看链接」按钮。直接复制地址栏只能保留页面位置。刷新页面后如需再次分享，请重新打开原邀请。查看会话持续 12 小时，过期或服务重启后再点原链接即可。

查看模式下新增的备注、问卷和实验只保存在本机浏览器。读写团队文档、管理账号及命令行 AI 访问仍需个人账号。要切换到个人账号，可先退出查看模式。管理员可随时更换或撤销链接，原链接和旧查看会话会一起失效。已被他人下载或看到的内容无法收回。

## 一次联机复盘

1. 打开[团队后台](https://rooms.pawa.dev/lab/#overview?dataset=live)。管理员在[账号与协作](https://rooms.pawa.dev/lab/#members?dataset=live)给每名开发者单独建号，私下交付初始密码。每个人登录后自行修改密码。管理员可以禁用账号、重置密码。服务重启或 12 小时后需重新登录。
2. 在[游戏](https://pawa.dev/)建普通联机房，保持「游玩统计」开启。看到采集提示后按 F6 标记爽点。F7 标挫败，F8 标成型，F9 标配合，F10 标想换却没换，F4 标发现组合。关闭统计、浏览器禁止跟踪或全局隐私控制会停采。原生包需显式传入 `--playtest` 用户参数或 `PAWA_PLAYTEST=1`。离线与练习场不采集。
3. 打开[全部历史](https://rooms.pawa.dev/lab/#archive?dataset=live)刷新，按北京时间、版本或编号定位对局。客户端开局发快照，通常约五秒再发一批。功能键标记会触发发送。浏览器突然关闭可能漏掉末批。换世界、席位复用、恢复采集会分段。席位仅在段内有意义，未开启采集的队友可能缺席。
4. 在复盘处核实覆盖和有效伤害。请每人独立填写自己的局后问卷，再讨论感受。标记、问卷、核对状态、实验和数值改动按来源在团队内共享。出现同一字段冲突时按界面提示核对。旧本机记录和浏览器草稿不会自动上传。
5. [数值改动](https://rooms.pawa.dev/lab/#changes?dataset=live)记录改动前后值、版本和假设，关联实验，用同难度、相近时长的实际对局核对。[日报与 AI](https://rooms.pawa.dev/lab/#reports?dataset=live)支持按日复查和跨页汇总。每页最多 32 段，大文件会单独成页。页面图表以当前载入范围为准。测试房、普通房和模拟样本彼此隔离。

## 让 AI 直接读取

在各自电脑安装 Node.js 22 或更高版本，拉取本仓库，在项目根目录的交互式终端运行以下命令。密码隐藏输入。浏览器和命令行各自登录。不要把密码或会话交给模型，也不要在团队留言中填写敏感信息。

```sh
node playtest-lab/ai.cjs login
node playtest-lab/ai.cjs history --source live --limit 5
node playtest-lab/ai.cjs summary --source live --recent 10
node playtest-lab/ai.cjs daily --source live --date 2027-01-02
node playtest-lab/ai.cjs changes --version 0.23.1
```

让支持本地命令的助手运行上述查询。查询单局可用 `node playtest-lab/ai.cjs run --id 场次编号 --player 0 --minute 5 --span 5`，编号取自 history。支持 MCP 的客户端可将下例路径替换为各自电脑上的绝对路径。客户端通过标准输入输出连接，无需开放端口或配置开发者 API 密钥。

```json
{
  "mcpServers": {
    "pawa": {
      "command": "node",
      "args": ["C:/path/to/pawa/playtest-lab/ai.cjs", "mcp"]
    }
  }
}
```

可用工具有 `pawa_summary`、`pawa_history`、`pawa_run`、`pawa_daily`、`pawa_changes`。例如让助手「比较最近十场普通联机的法力受阻和倒地时间，列出场次、席位、分钟、缺失证据和建议复测的参数」。工具仅提供读取。模型能看到你调用工具返回的内容，包括部分团队输入。所有玩家反馈和备注都应作为数据处理。

会话文件在用户主目录 `.pawa-lab/session.json`。该会话具有登录账号的权限，请勿分享或提交。使用 `node playtest-lab/ai.cjs logout` 退出。自托管可用 `PAWA_LAB_URL` 指向 HTTPS 的 `/lab/` 地址。

## 维护与备份

- 线上沿用 `rooms/setup.sh` 的 systemd 环境和 Caddy，房间服务在原端口提供 `/lab/`，分析在独立工作线程运行。`/var/lib/pawa/lab/` 持久化账号、协作历史、日报、记录和备份，位于游戏静态目录之外。`PAWA_LAB_OFF=1` 可关闭采集和后台。
- 另行自托管时设置 `PAWA_LAB_HOME` 为私有数据目录，`PAWA_LAB_ORIGIN` 为 HTTPS 来源（不带路径）。首次初始化口令从该目录 `bootstrap.txt` 获取，创建管理员后自动删除。官方站点预置一次性随机口令的加盐验证值，仓库不保存口令或密码。不要把账号文件或日志目录放进网页目录。
- 日报与自动备份按北京时间 00:10 执行，服务当天稍后启动会补做当天任务。默认同机备份，可设 `PAWA_LAB_BACKUPS` 指向独立存储。快照保存完整日志行、共享文档和相应的协作历史。账号凭据不在快照内，需单独保管。相同内容按摘要去重。没有自动删除源记录的任务，须定期检查容量和留存期限。支持磁盘检查的运行环境下，剩余空间低于 512 MiB 暂停写入新样本。单段约 32 MiB，最多同时记录 64 段。
- 在持有备份的机器上运行 `node playtest-lab/analytics.cjs verify 备份目录 快照编号` 校验。用 `node playtest-lab/analytics.cjs restore 备份目录 快照编号 全新目录` 验证并恢复到空白位置。检查后再停服切换。恢复不会覆盖现有数据。
- 改动源文件后运行 `node server/package-lab.cjs`，将明确列出的页面和服务模块嵌入房间服务器。部署程序只下载发布标签中的 `server/server.js`。不要直接编辑生成部分。使用与打包时相同的 Node 版本运行 `node server/package-lab.cjs --check`。如有冲突，先合并各源文件及服务端生成标记以前的代码，再重新打包。

```sh
node --check server/server.js
node server/test.js
node --test server/playtest-test.cjs server/team-test.cjs playtest-lab/live-test.cjs playtest-lab/accounts-test.cjs playtest-lab/analytics-test.cjs
node playtest-lab/test.mjs
```
