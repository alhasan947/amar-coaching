import type { HTMLAttributes } from "react";
import { cn } from "@/lib/utils";

export interface ContainerProps extends HTMLAttributes<HTMLDivElement> {
  size?: "md" | "lg" | "xl";
}

const WIDTH_CLASSES: Record<NonNullable<ContainerProps["size"]>, string> = {
  md: "max-w-3xl",
  lg: "max-w-5xl",
  xl: "max-w-6xl",
};

/**
 * Responsive page width container preventing horizontal overflow.
 */
export function Container({ className, size = "lg", children, ...props }: ContainerProps) {
  return (
    <div
      className={cn("mx-auto w-full px-4 sm:px-6 lg:px-8", WIDTH_CLASSES[size], className)}
      {...props}
    >
      {children}
    </div>
  );
}
