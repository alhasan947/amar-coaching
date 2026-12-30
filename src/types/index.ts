export type UserRole = "admin" | "student";

export type LanguageCode = "bn" | "en";

export type ThemeMode = "light" | "dark";

export type FeeStatus = "Paid" | "Partial" | "Due";

export type NoticeCategory = "Class Update" | "Holiday" | "Exam" | "General";

export interface Batch {
  id: string;
  name: string;
  monthlyFee: number;
  capacity: number;
  createdAt: string;
  updatedAt: string;
}

export interface Profile {
  id: string;
  role: UserRole;
  studentId: string | null;
  fullName: string;
  phone: string | null;
  batchId: string | null;
  enrolledMonth: string | null; // YYYY-MM-01
  isBlocked: boolean;
  preferredLanguage: LanguageCode;
  theme: ThemeMode;
  createdAt: string;
  updatedAt: string;
}

export interface StudentMonthlyFee {
  id: string;
  studentId: string;
  feeMonth: string; // YYYY-MM-01
  totalFee: number;
  createdAt: string;
}

export interface MonthlyFeeSummary extends StudentMonthlyFee {
  paidAmount: number;
  dueAmount: number;
  status: FeeStatus;
}

export interface Payment {
  id: string;
  studentMonthlyFeeId: string;
  amount: number;
  paidAt: string;
  createdBy: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface Notice {
  id: string;
  title: string;
  description: string;
  category: NoticeCategory;
  isPinned: boolean;
  publishedAt: string;
  createdBy: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface AppSettings {
  coachingName: string;
  fixedWelcomeMessageBn: string;
  fixedWelcomeMessageEn: string;
}

export interface AdminDashboardStats {
  totalStudents: number;
  totalBatches: number;
  totalFeeCollected: number;
  totalDueFee: number;
  currentMonthCollection: number;
  selectedMonth: string;
  selectedMonthCollection: number;
  selectedMonthDue: number;
}

export interface StudentFeeOverview {
  totalPaid: number;
  totalDue: number;
  paidMonths: number;
  lastPaymentAmount: number | null;
  lastPaymentDate: string | null;
}
