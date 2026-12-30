import type { ReactNode } from "react";
import { Container } from "@/components/ui/Container";

export interface ResponsiveShellProps {
  coachingName: string;
  subtitle?: string;
  children: ReactNode;
}

/**
 * Minimal responsive layout foundation for Phase 1.
 * Full role-specific sidebars and drawers will be mounted in the layout phase.
 */
export function ResponsiveShell({ coachingName, subtitle, children }: ResponsiveShellProps) {
  return (
    <div className="min-h-screen bg-[var(--bg-primary)] text-[var(--text-primary)]">
      <header className="border-b border-[var(--border-subtle)] bg-[var(--bg-card)]">
        <Container size="xl" className="flex min-h-16 items-center justify-between gap-4 py-3">
          <div className="min-w-0">
            <p className="truncate text-base font-semibold tracking-tight sm:text-lg">
              {coachingName}
            </p>
            {subtitle ? (
              <p className="truncate text-xs text-[var(--text-secondary)] sm:text-sm">{subtitle}</p>
            ) : null}
          </div>
        </Container>
      </header>

      <main className="py-8 sm:py-10">
        <Container size="lg">{children}</Container>
      </main>
    </div>
  );
}
