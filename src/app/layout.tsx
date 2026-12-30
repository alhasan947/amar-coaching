import type { Metadata, Viewport } from "next";
import type { ReactNode } from "react";
import { getCoachingName } from "@/lib/env";
import "./globals.css";

const coachingName = getCoachingName();

export const metadata: Metadata = {
  title: `${coachingName} — Coaching Management System`,
  description: `Private coaching management portal for ${coachingName}.`,
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
};

export default function RootLayout({ children }: Readonly<{ children: ReactNode }>) {
  return (
    <html lang="bn" suppressHydrationWarning>
      <body className="min-h-screen antialiased">{children}</body>
    </html>
  );
}
