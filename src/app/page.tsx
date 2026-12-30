import { ResponsiveShell } from "@/components/layout/ResponsiveShell";
import { Card } from "@/components/ui/Card";
import { getSystemConfigStatus } from "@/services/configService";

export default function HomePage() {
  const status = getSystemConfigStatus();

  return (
    <ResponsiveShell coachingName={status.coachingName} subtitle="Phase 1 — Project Foundation">
      <div className="space-y-6">
        <Card>
          <h1 className="text-xl font-semibold tracking-tight sm:text-2xl">
            {status.coachingName}
          </h1>
          <p className="mt-2 text-sm text-[var(--text-secondary)]">
            Private Coaching Management System foundation is initialized. Authentication, database
            schema, and role-protected dashboards will be added in upcoming phases.
          </p>
        </Card>

        <Card>
          <h2 className="text-base font-semibold">Environment Configuration Status</h2>
          {status.isConfigured ? (
            <p className="mt-2 text-sm text-[var(--status-success)]">
              Public Supabase environment variables are configured.
            </p>
          ) : (
            <div className="mt-2 space-y-2 text-sm text-[var(--text-secondary)]">
              <p>
                Copy{" "}
                <code className="rounded bg-[var(--bg-secondary)] px-1.5 py-0.5">.env.example</code>{" "}
                to{" "}
                <code className="rounded bg-[var(--bg-secondary)] px-1.5 py-0.5">.env.local</code>{" "}
                and provide valid project values for:
              </p>
              <ul className="list-inside list-disc space-y-1 font-mono text-xs sm:text-sm">
                {status.missingOrInvalidKeys.map((key) => (
                  <li key={key}>{key}</li>
                ))}
              </ul>
            </div>
          )}
        </Card>
      </div>
    </ResponsiveShell>
  );
}
