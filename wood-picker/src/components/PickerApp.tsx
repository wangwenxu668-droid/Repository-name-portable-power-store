"use client";

import { useEffect, useMemo, useState, useTransition } from "react";
import { ProductCard } from "./ProductCard";
import {
  CATEGORIES,
  type CategoryId,
  type Platform,
  type ProductQuery,
  type ProductsResponse,
} from "../lib/types";

type SortKey = NonNullable<ProductQuery["sort"]>;

export function PickerApp() {
  const [category, setCategory] = useState<CategoryId | "all">("all");
  const [platform, setPlatform] = useState<Platform | "all">("all");
  const [sort, setSort] = useState<SortKey>("sales");
  const [q, setQ] = useState("");
  const [data, setData] = useState<ProductsResponse | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [isPending, startTransition] = useTransition();

  const queryString = useMemo(() => {
    const params = new URLSearchParams({
      category,
      platform,
      sort,
    });
    if (q.trim()) params.set("q", q.trim());
    return params.toString();
  }, [category, platform, sort, q]);

  useEffect(() => {
    const controller = new AbortController();
    startTransition(() => {
      setError(null);
    });

    fetch(`/api/products?${queryString}`, { signal: controller.signal })
      .then(async (res) => {
        if (!res.ok) throw new Error(`加载失败 (${res.status})`);
        return (await res.json()) as ProductsResponse;
      })
      .then((json) => {
        startTransition(() => setData(json));
      })
      .catch((err: unknown) => {
        if (err instanceof DOMException && err.name === "AbortError") return;
        startTransition(() => {
          setError(err instanceof Error ? err.message : "加载失败");
        });
      });

    return () => controller.abort();
  }, [queryString]);

  return (
    <div className="shell">
      <header className="hero">
        <h1 className="brand">
          木选 <span>WoodPick</span>
        </h1>
        <p className="lede">
          美区 Amazon + TikTok 木质家居选品台：床头柜、马桶置物架、鞋柜、斗柜、橱柜。
          对比售价、近 30 天销量与评论，先筛出值得跟的木制爆款。
        </p>
        <div className="badge-row">
          <span className={`badge ${data?.meta.amazonMode === "live" ? "live" : "sample"}`}>
            <span className="dot" />
            Amazon：{data?.meta.amazonMode === "live" ? "实时" : "样例"}（Rainforest）
          </span>
          <span className={`badge ${data?.meta.tiktokMode === "live" ? "live" : "sample"}`}>
            <span className="dot" />
            TikTok：{data?.meta.tiktokMode === "live" ? "实时" : "样例"}（FastMoss）
          </span>
          <span className="badge">仅木质家居 · US</span>
        </div>
      </header>

      <section className="panel">
        <div className="filters">
          <div className="category-tabs">
            <button
              type="button"
              className={`chip ${category === "all" ? "active" : ""}`}
              onClick={() => setCategory("all")}
            >
              全部品类
            </button>
            {CATEGORIES.map((item) => (
              <button
                key={item.id}
                type="button"
                className={`chip ${category === item.id ? "active" : ""}`}
                onClick={() => setCategory(item.id)}
              >
                {item.label}
              </button>
            ))}
          </div>

          <div className="controls">
            <div className="field">
              <label htmlFor="q">关键词</label>
              <input
                id="q"
                value={q}
                onChange={(e) => setQ(e.target.value)}
                placeholder="搜标题 / 材质 / 店铺，如 oak、bamboo"
              />
            </div>
            <div className="field">
              <label htmlFor="platform">平台</label>
              <select
                id="platform"
                value={platform}
                onChange={(e) => setPlatform(e.target.value as Platform | "all")}
              >
                <option value="all">Amazon + TikTok</option>
                <option value="amazon">仅 Amazon US</option>
                <option value="tiktok">仅 TikTok US</option>
              </select>
            </div>
            <div className="field">
              <label htmlFor="sort">排序</label>
              <select
                id="sort"
                value={sort}
                onChange={(e) => setSort(e.target.value as SortKey)}
              >
                <option value="sales">近30天销量 ↓</option>
                <option value="reviews">评论数 ↓</option>
                <option value="rating">评分 ↓</option>
                <option value="price_asc">售价 ↑</option>
                <option value="price_desc">售价 ↓</option>
              </select>
            </div>
          </div>
        </div>
        <div className="meta-bar">
          <span>
            {isPending ? "刷新中…" : `共 ${data?.meta.total ?? 0} 款木质商品`}
          </span>
          <span>Chrome 可直接打开使用 · 样例可先筛逻辑</span>
        </div>
      </section>

      {error ? <div className="empty">{error}</div> : null}
      {!error && !data ? <div className="loading">正在加载选品数据…</div> : null}
      {data && data.products.length === 0 ? (
        <div className="empty">没有匹配商品，换个品类或关键词试试。</div>
      ) : null}

      {data && data.products.length > 0 ? (
        <div className="grid">
          {data.products.map((product, index) => (
            <ProductCard key={product.id} product={product} index={index} />
          ))}
        </div>
      ) : null}
    </div>
  );
}
