export const referralStatusLabels: Record<string, string> = {
  submitted: "Nueva",
  under_review: "En revisión",
  information_requested: "Información pendiente",
  under_assessment: "En evaluación",
  converted_to_case: "Convertida en caso",
  guided: "Orientación disponible",
  closed: "Cerrada",
};

export const priorityLabels: Record<string, string> = {
  low: "Baja",
  medium: "Media",
  high: "Alta",
};

export type StudentEnrollment = {
  id: string;
  education_level: string;
  grade: string;
  section: string;
  student: {
    id: string;
    permanent_code: string;
    first_name: string;
    last_name: string;
    birth_date: string | null;
  };
};

export type ReferralItem = {
  id: string;
  observed_reason: string;
  frequency: string;
  observed_impact: string;
  previous_actions: string | null;
  priority: "low" | "medium" | "high";
  status: string;
  submitted_at: string;
  student: StudentEnrollment["student"];
  enrollment: Pick<StudentEnrollment, "education_level" | "grade" | "section">;
};

export function fullName(student: StudentEnrollment["student"]) {
  return `${student.first_name} ${student.last_name}`;
}

export function initials(student: StudentEnrollment["student"]) {
  return `${student.first_name[0] ?? ""}${student.last_name[0] ?? ""}`.toUpperCase();
}

export function ageFromBirthDate(value: string | null) {
  if (!value) return null;
  const birth = new Date(`${value}T00:00:00`);
  const today = new Date();
  let age = today.getFullYear() - birth.getFullYear();
  const month = today.getMonth() - birth.getMonth();
  if (month < 0 || (month === 0 && today.getDate() < birth.getDate())) age -= 1;
  return age;
}
