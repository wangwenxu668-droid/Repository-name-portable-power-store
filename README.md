# WoodPick · 木选

美区 Amazon + TikTok 木质家居选品工具（床头柜 / 马桶置物架 /鞋柜 / 斗柜 / 橱柜）。

## 本地运行

```bash
cd wood-picker
npm install
npm run dev
```

Chrome 打开：http://127.0.0.1:3000

## SketchUp 插件（产品图 → 板件骨架）

跨境电商品类图转可编辑分离板件，见 [`product-panel-skeleton/README_zh.md`](product-panel-skeleton/README_zh.md)（SketchUp 2020 Windows，中文界面）。

## 数据说明

当前默认使用**样例数据**（界面会标注）。接入实时数据时在 Cursor Secrets 绑定：

- `FASTMOSS_API_KEY` — TikTok（FastMoss）
- `RAINFOREST_API_KEY` — Amazon US（Rainforest API）
