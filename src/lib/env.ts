import { z } from "zod";
import { DEFAULT_COACHING_NAME } from "./constants";

const publicEnvSchema = z.object({
  NEXT_PUBLIC_SUPABASE_URL: z
    .string()
    .url("NEXT_PUBLIC_SUPABASE_URL must be a valid URL")
    .refine(
      (val) => !val.includes("your-project-id"),
      "NEXT_PUBLIC_SUPABASE_URL must not use the example placeholder"
    ),
  NEXT_PUBLIC_SUPABASE_ANON_KEY: z
    .string()
    .min(1, "NEXT_PUBLIC_SUPABASE_ANON_KEY is required")
    .refine(
      (val) => val !== "your-supabase-anon-key",
      "NEXT_PUBLIC_SUPABASE_ANON_KEY must not use the example placeholder"
    ),
  NEXT_PUBLIC_COACHING_NAME: z.string().min(1).default(DEFAULT_COACHING_NAME),
  NEXT_PUBLIC_APP_URL: z.string().url().default("http://localhost:3000"),
});

const serverEnvSchema = publicEnvSchema.extend({
  SUPABASE_SERVICE_ROLE_KEY: z
    .string()
    .min(1, "SUPABASE_SERVICE_ROLE_KEY is required")
    .refine(
      (val) => val !== "your-supabase-service-role-key",
      "SUPABASE_SERVICE_ROLE_KEY must not use the example placeholder"
    ),
  ADMIN_RECOVERY_EMAIL: z
    .string()
    .email("ADMIN_RECOVERY_EMAIL must be a valid email")
    .refine(
      (val) => val !== "admin@example.com",
      "ADMIN_RECOVERY_EMAIL must not use the example placeholder"
    ),
});

export type PublicEnv = z.infer<typeof publicEnvSchema>;
export type ServerEnv = z.infer<typeof serverEnvSchema>;

export interface EnvValidationStatus {
  isConfigured: boolean;
  coachingName: string;
  missingOrInvalidKeys: string[];
}

/**
 * Returns the configured coaching name or the safe placeholder.
 */
export function getCoachingName(): string {
  const configured = process.env.NEXT_PUBLIC_COACHING_NAME?.trim();
  return configured && configured.length > 0 ? configured : DEFAULT_COACHING_NAME;
}

/**
 * Inspects public environment variables without throwing during Phase 1 startup
 * and without exposing any secret values.
 */
export function getPublicEnvStatus(): EnvValidationStatus {
  const result = publicEnvSchema.safeParse({
    NEXT_PUBLIC_SUPABASE_URL: process.env.NEXT_PUBLIC_SUPABASE_URL,
    NEXT_PUBLIC_SUPABASE_ANON_KEY: process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY,
    NEXT_PUBLIC_COACHING_NAME: getCoachingName(),
    NEXT_PUBLIC_APP_URL: process.env.NEXT_PUBLIC_APP_URL ?? "http://localhost:3000",
  });

  if (result.success) {
    return {
      isConfigured: true,
      coachingName: result.data.NEXT_PUBLIC_COACHING_NAME,
      missingOrInvalidKeys: [],
    };
  }

  const missingOrInvalidKeys = Array.from(
    new Set(result.error.issues.map((issue) => String(issue.path[0] ?? "UNKNOWN")))
  );

  return {
    isConfigured: false,
    coachingName: getCoachingName(),
    missingOrInvalidKeys,
  };
}

/**
 * Validates and returns public environment variables.
 * Throws a clear error when required Supabase client variables are missing.
 */
export function requirePublicEnv(): PublicEnv {
  return publicEnvSchema.parse({
    NEXT_PUBLIC_SUPABASE_URL: process.env.NEXT_PUBLIC_SUPABASE_URL,
    NEXT_PUBLIC_SUPABASE_ANON_KEY: process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY,
    NEXT_PUBLIC_COACHING_NAME: getCoachingName(),
    NEXT_PUBLIC_APP_URL: process.env.NEXT_PUBLIC_APP_URL ?? "http://localhost:3000",
  });
}

/**
 * Validates and returns server-only environment variables.
 * Never call this in client components.
 */
export function requireServerEnv(): ServerEnv {
  if (typeof window !== "undefined") {
    throw new Error("requireServerEnv() cannot be called in a browser environment.");
  }

  return serverEnvSchema.parse({
    NEXT_PUBLIC_SUPABASE_URL: process.env.NEXT_PUBLIC_SUPABASE_URL,
    NEXT_PUBLIC_SUPABASE_ANON_KEY: process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY,
    NEXT_PUBLIC_COACHING_NAME: getCoachingName(),
    NEXT_PUBLIC_APP_URL: process.env.NEXT_PUBLIC_APP_URL ?? "http://localhost:3000",
    SUPABASE_SERVICE_ROLE_KEY: process.env.SUPABASE_SERVICE_ROLE_KEY,
    ADMIN_RECOVERY_EMAIL: process.env.ADMIN_RECOVERY_EMAIL,
  });
}
