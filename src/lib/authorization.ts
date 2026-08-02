export type Role = "psychologist" | "teacher" | "guardian" | "director" | "school_admin" | "technical_admin";

export type AccessContext = {
  role: Role;
  assignedStudentIds?: readonly string[];
  assignedCaseIds?: readonly string[];
  relatedStudentIds?: readonly string[];
};

export function canViewStudent(context: AccessContext, studentId: string) {
  if (context.role === "teacher" || context.role === "psychologist") {
    return context.assignedStudentIds?.includes(studentId) ?? false;
  }
  if (context.role === "guardian") {
    return context.relatedStudentIds?.includes(studentId) ?? false;
  }
  return context.role === "school_admin";
}

export function canViewClinicalRecord(context: AccessContext, caseId: string) {
  return context.role === "psychologist" && (context.assignedCaseIds?.includes(caseId) ?? false);
}

export function canCreateReferral(context: AccessContext, studentId: string) {
  return context.role === "teacher" && (context.assignedStudentIds?.includes(studentId) ?? false);
}

export function isMethodAllowedForRoles(provider: string | undefined, roles: readonly string[]) {
  const requiresGoogle = roles.some((role) => ["psychologist", "psychology_coordinator", "teacher"].includes(role));
  const requiresPassword = roles.some((role) => ["guardian", "school_admin", "technical_admin"].includes(role));
  if (requiresGoogle && provider !== "google") return false;
  if (requiresPassword && provider !== "email") return false;
  return requiresGoogle || requiresPassword || roles.includes("director");
}
