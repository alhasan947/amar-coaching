import type { HTMLAttributes } from "react";
import { cn } from "@/lib/utils";

export interface CardProps extends HTMLAttributes<HTMLDivElement> {
  padded?: boolean;
}

/**
 * Soft-white / dark-surface card container with subtle border and shadow.
 */
export function Card({ className, padded = true, children, ...props }: CardProps) {
  return (
    <div
      className={cn(
        "rounded-xl border border-[var(--border-subtle)] bg-[var(--bg-card)] shadow-xs",
        padded ? "p-5 sm:p-6" : "",
        className
      )}
      {...props}
    >
      {children}
    </div>
  );
}
