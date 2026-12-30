import { cn } from "@/lib/utils";

export interface SpinnerProps {
  label?: string;
  size?: "sm" | "md" | "lg";
  className?: string;
}

const SPINNER_SIZES = {
  sm: "h-4 w-4 border-2",
  md: "h-6 w-6 border-2",
  lg: "h-8 w-8 border-[3px]",
} as const;

/**
 * Minimal accessible loading indicator.
 */
export function Spinner({ label = "Loading", size = "md", className }: SpinnerProps) {
  return (
    <span
      role="status"
      aria-label={label}
      className={cn("inline-flex items-center gap-2", className)}
    >
      <span
        aria-hidden="true"
        className={cn(
          "animate-spin rounded-full border-[var(--accent-primary)] border-t-transparent",
          SPINNER_SIZES[size]
        )}
      />
      <span className="sr-only">{label}</span>
    </span>
  );
}
