import { SAMPLE_PRODUCTS } from "../data/sample-products";
import type {
  CategoryId,
  Platform,
  Product,
  ProductQuery,
  ProductsResponse,
} from "./types";

function hasFastmossKey(): boolean {
  return Boolean(process.env.FASTMOSS_API_KEY?.trim());
}

function hasRainforestKey(): boolean {
  return Boolean(process.env.RAINFOREST_API_KEY?.trim());
}

/**
 * Live TikTok pull via FastMoss HTTP API (when key is bound).
 * Until then we serve labeled sample rows only — no scraping.
 */
async function fetchTikTokLive(_category: CategoryId): Promise<Product[]> {
  const key = process.env.FASTMOSS_API_KEY?.trim();
  if (!key) return [];
  // Placeholder for FastMoss OpenAPI wiring once the user binds FASTMOSS_API_KEY.
  // Keep sample fallback so the UI stays usable without credits/keys.
  return [];
}

/**
 * Live Amazon US pull via Rainforest API (when key is bound).
 */
async function fetchAmazonLive(_category: CategoryId): Promise<Product[]> {
  const key = process.env.RAINFOREST_API_KEY?.trim();
  if (!key) return [];
  return [];
}

function filterAndSort(
  products: Product[],
  query: ProductQuery,
): Product[] {
  const q = query.q?.trim().toLowerCase() ?? "";
  let list = products.filter((p) => {
    if (query.category && query.category !== "all" && p.category !== query.category) {
      return false;
    }
    if (query.platform && query.platform !== "all" && p.platform !== query.platform) {
      return false;
    }
    if (!q) return true;
    return (
      p.title.toLowerCase().includes(q) ||
      p.material.toLowerCase().includes(q) ||
      p.shopName.toLowerCase().includes(q)
    );
  });

  const sort = query.sort ?? "sales";
  list = [...list].sort((a, b) => {
    switch (sort) {
      case "price_asc":
        return a.price - b.price;
      case "price_desc":
        return b.price - a.price;
      case "reviews":
        return b.reviewCount - a.reviewCount;
      case "rating":
        return b.rating - a.rating;
      case "sales":
      default:
        return b.sales30d - a.sales30d;
    }
  });

  return list;
}

export async function getProducts(
  query: ProductQuery = {},
): Promise<ProductsResponse> {
  const tiktokLive = hasFastmossKey();
  const amazonLive = hasRainforestKey();

  const categories: CategoryId[] = query.category && query.category !== "all"
    ? [query.category]
    : [
        "nightstand",
        "toilet_rack",
        "shoe_cabinet",
        "dresser",
        "cabinet",
      ];

  const live: Product[] = [];
  for (const category of categories) {
    if (!query.platform || query.platform === "all" || query.platform === "tiktok") {
      live.push(...(await fetchTikTokLive(category)));
    }
    if (!query.platform || query.platform === "all" || query.platform === "amazon") {
      live.push(...(await fetchAmazonLive(category)));
    }
  }

  const sampleNeeded = (platform: Platform) => {
    if (platform === "tiktok") return !tiktokLive || live.every((p) => p.platform !== "tiktok");
    return !amazonLive || live.every((p) => p.platform !== "amazon");
  };

  const sample = SAMPLE_PRODUCTS.filter((p) => sampleNeeded(p.platform));
  const merged = [...live, ...sample];
  const products = filterAndSort(merged, query);

  return {
    products,
    meta: {
      total: products.length,
      amazonMode: amazonLive ? "live" : "sample",
      tiktokMode: tiktokLive ? "live" : "sample",
      generatedAt: new Date().toISOString(),
    },
  };
}
