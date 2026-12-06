# 星布谷地 · 菜谱查询

一个纯静态的菜谱查询网页，手机/电脑都能开，搜菜名、材料、厨具都行。

## 网址

https://aoleaaa.github.io/-/

## 怎么部署（一次性，3 分钟）

1. 打开 https://github.com/Aoleaaa/-
2. 点 **Add file → Upload files**
3. 把本文件夹里的 `index.html`、`data.json`、`README.md`、`tools`、`.github` 全部拖进去
4. 下面点 **Commit changes**
5. 进 **Settings → Pages**，Source 选 **Deploy from a branch**，分支选 **main**，目录选 **/(root)**，点 **Save**
6. 等 1～2 分钟，访问 https://aoleaaa.github.io/-/

## 自动更新

`.github/workflows/update.yml` 每天北京时间 04:00 自动跑一次：

- 调用 `tools/scrape.ps1` 抓取攻略站
- 只在发现「数据里没有的新菜」时才写入 `data.json` 并提交
- 抓不到、页面改版、解析失败 → 什么都不做，不会破坏现有数据

也可以在仓库的 **Actions** 页面手动点 **Run workflow** 立即跑一次。

## 数据来源

- 招牌菜 / 宴客菜 / 秘制菜：九游攻略站
- 简单菜：游戏宝文字版

简单菜的「厨具」是按菜名归类的推断值，页面已标注。还差「奇迹盛宴」系列（概率产出，攻略站无配方）。
