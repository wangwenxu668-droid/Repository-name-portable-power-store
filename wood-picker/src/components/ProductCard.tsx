import type { Product } from "../lib/types";
import { CATEGORIES } from "../lib/types";

function formatNumber(n: number): string {
  return new Intl.NumberFormat("en-US").format(n);
}

function formatMoney(n: number): string {
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
  }).format(n);
}

export function ProductCard({ product, index }: { product: Product; index: number }) {
  const category = CATEGORIES.find((c) => c.id === product.category);

  return (
    <article className="card" style={{ animationDelay: `${Math.min(index, 12) * 40}ms` }}>
      <div className="card-media">
        <img src={product.imageUrl} alt={product.title} loading="lazy" />
        <span className={`platform-tag ${product.platform}`}>
          {product.platform === "amazon" ? "Amazon US" : "TikTok US"}
        </span>
        {product.source === "sample" ? <span className="source-tag">样例数据</span> : null}
      </div>
      <div className="card-body">
        <p className="material">
          {category?.label ?? product.category} · {product.material}
        </p>
        <h3 className="card-title">{product.title}</h3>
        <div className="metrics">
          <div className="metric">
            <strong>{formatMoney(product.price)}</strong>
            <span>售价</span>
          </div>
          <div className="metric">
            <strong>{formatNumber(product.sales30d)}</strong>
            <span>近30天销量</span>
          </div>
          <div className="metric">
            <strong title={`${product.rating.toFixed(1)} · ${formatNumber(product.reviewCount)}`}>
              {product.rating.toFixed(1)} / {formatNumber(product.reviewCount)}
            </strong>
            <span>评分/评论</span>
          </div>
        </div>
        <div className="card-foot">
          <span className="shop">{product.shopName}</span>
          <a className="open-link" href={product.productUrl} target="_blank" rel="noreferrer">
            打开 →
          </a>
        </div>
      </div>
    </article>
  );
}
