import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "木选 WoodPick · 美区木质家居选品",
  description:
    "对比美区 Amazon 与 TikTok 的木质床头柜、马桶置物架、鞋柜、斗柜、橱柜：售价、销量、评论。",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="zh-CN">
      <head>
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link rel="preconnect" href="https://fonts.gstatic.com" crossOrigin="" />
        <link
          href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Syne:wght@600;700;800&display=swap"
          rel="stylesheet"
        />
      </head>
      <body>{children}</body>
    </html>
  );
}
