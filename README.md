# edgeone-books

原创中文交互电子书架聚合仓库，部署在腾讯云 EdgeOne Makers 中国大陆节点（只占 **1 个** EdgeOne 项目配额）。

- 线上地址：<https://books.androidftp.top/>

## 收录书籍

| 路径 | 书名 | 上游仓库 |
| --- | --- | --- |
| `/` | 书架首页 | 本仓库 `portal/`（另含独立站《从神经元到大模型》入口） |
| `/finance/` | 《从金融零基础到量化研究者》 | [chenxuan520/finance-to-quant](https://github.com/chenxuan520/finance-to-quant) |
| `/evolution/` | 《地球生命演化史》（60 章全彩图版） | [chenxuan520/earth-life-evolution](https://github.com/chenxuan520/earth-life-evolution) |

## 自动同步机制

GitHub Actions 每天北京时间 **06:10** 自动比对上游最新 `HEAD` SHA 与线上 `build-meta.json`，无改动跳过（0 额度消耗），有更新自动重编发布。
