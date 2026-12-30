import { CURRENCY_SYMBOL, DISPLAY_TIMEZONE } from "./constants";

/**
 * Formats an amount in BDT using standard comma grouping.
 */
export function formatBDT(amount: number): string {
  const formatted = new Intl.NumberFormat("en-BD", {
    minimumFractionDigits: 0,
    maximumFractionDigits: 2,
  }).format(amount);
  return `${CURRENCY_SYMBOL}${formatted}`;
}

/**
 * Formats a timestamp in Bangladesh local time (Asia/Dhaka).
 */
export function formatDhakaDateTime(value: string | Date, locale: "bn" | "en" = "en"): string {
  const date = typeof value === "string" ? new Date(value) : value;
  const intlLocale = locale === "bn" ? "bn-BD" : "en-BD";

  return new Intl.DateTimeFormat(intlLocale, {
    timeZone: DISPLAY_TIMEZONE,
    year: "numeric",
    month: "short",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
  }).format(date);
}

/**
 * Formats a calendar date in Bangladesh local time (Asia/Dhaka).
 */
export function formatDhakaDate(value: string | Date, locale: "bn" | "en" = "en"): string {
  const date = typeof value === "string" ? new Date(value) : value;
  const intlLocale = locale === "bn" ? "bn-BD" : "en-BD";

  return new Intl.DateTimeFormat(intlLocale, {
    timeZone: DISPLAY_TIMEZONE,
    year: "numeric",
    month: "short",
    day: "2-digit",
  }).format(date);
}
