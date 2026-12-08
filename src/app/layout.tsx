import type { Metadata } from "next";
import "./globals.css";
import "@/styles/base.css";
import "@/styles/landing.css";
import "@/styles/arcade.css";
import "@/styles/game.css";
import "@/styles/celebration.css";
import "@/styles/mobile.css";

export const metadata: Metadata = {
  title: "Faith Trivia",
  description: "Play together. Grow together. Bible and general fun games for everyone.",
  applicationName: "Faith Trivia",
  appleWebApp: { capable: true, title: "Faith Trivia", statusBarStyle: "black-translucent" },
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="en">
      <body suppressHydrationWarning>{children}</body>
    </html>
  );
}
