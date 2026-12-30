import { getPublicEnvStatus, type EnvValidationStatus } from "@/lib/env";

/**
 * Server-side service helper returning safe public configuration status
 * without exposing secret environment values.
 */
export function getSystemConfigStatus(): EnvValidationStatus {
  return getPublicEnvStatus();
}
