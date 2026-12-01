import { NextRequest, NextResponse } from "next/server";
import { getProducts } from "../../../lib/catalog";
import type { CategoryId, Platform, ProductQuery } from "../../../lib/types";

const CATEGORY_SET = new Set<CategoryId>([
  "nightstand",
  "toilet_rack",
  "shoe_cabinet",
  "dresser",
  "cabinet",
]);

const PLATFORM_SET = new Set<Platform>(["amazon", "tiktok"]);
const SORT_SET = new Set(["sales", "price_asc", "price_desc", "reviews", "rating"]);

export async function GET(request: NextRequest) {
  const params = request.nextUrl.searchParams;
  const categoryRaw = params.get("category") ?? "all";
  const platformRaw = params.get("platform") ?? "all";
  const sortRaw = params.get("sort") ?? "sales";

  const query: ProductQuery = {
    category:
      categoryRaw === "all" || CATEGORY_SET.has(categoryRaw as CategoryId)
        ? (categoryRaw as ProductQuery["category"])
        : "all",
    platform:
      platformRaw === "all" || PLATFORM_SET.has(platformRaw as Platform)
        ? (platformRaw as ProductQuery["platform"])
        : "all",
    q: params.get("q") ?? undefined,
    sort: SORT_SET.has(sortRaw)
      ? (sortRaw as ProductQuery["sort"])
      : "sales",
  };

  const data = await getProducts(query);
  return NextResponse.json(data, {
    headers: {
      "Cache-Control": "no-store",
    },
  });
}
