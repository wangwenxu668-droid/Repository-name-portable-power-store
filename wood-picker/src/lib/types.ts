export type Platform = "amazon" | "tiktok";

export type CategoryId =
  | "nightstand"
  | "toilet_rack"
  | "shoe_cabinet"
  | "dresser"
  | "cabinet";

export interface Product {
  id: string;
  platform: Platform;
  category: CategoryId;
  title: string;
  material: string;
  price: number;
  currency: "USD";
  sales30d: number;
  reviewCount: number;
  rating: number;
  imageUrl: string;
  productUrl: string;
  shopName: string;
  region: "US";
  source: "live" | "sample";
}

export interface ProductQuery {
  category?: CategoryId | "all";
  platform?: Platform | "all";
  q?: string;
  sort?: "sales" | "price_asc" | "price_desc" | "reviews" | "rating";
}

export interface ProductsResponse {
  products: Product[];
  meta: {
    total: number;
    amazonMode: "live" | "sample";
    tiktokMode: "live" | "sample";
    generatedAt: string;
  };
}

export const CATEGORIES: {
  id: CategoryId;
  label: string;
  en: string;
  keywords: string[];
}[] = [
  {
    id: "nightstand",
    label: "床头柜",
    en: "Nightstand",
    keywords: ["wood nightstand", "wooden bedside table"],
  },
  {
    id: "toilet_rack",
    label: "马桶置物架",
    en: "Toilet storage",
    keywords: ["wood toilet storage", "wooden bathroom shelf"],
  },
  {
    id: "shoe_cabinet",
    label: "鞋柜",
    en: "Shoe cabinet",
    keywords: ["wood shoe cabinet", "wooden shoe rack"],
  },
  {
    id: "dresser",
    label: "斗柜",
    en: "Chest of drawers",
    keywords: ["wood dresser", "wooden chest of drawers"],
  },
  {
    id: "cabinet",
    label: "橱柜",
    en: "Cabinet",
    keywords: ["wood cabinet", "wooden storage cabinet"],
  },
];
