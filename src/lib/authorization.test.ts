import { describe, expect, it } from "vitest";
import { canCreateReferral, canViewClinicalRecord, canViewStudent, isMethodAllowedForRoles } from "./authorization";

describe("fronteras de autorización", () => {
  it("permite al docente trabajar solo con estudiantes asignados", () => {
    const teacher = { role: "teacher" as const, assignedStudentIds: ["student-a"] };
    expect(canViewStudent(teacher, "student-a")).toBe(true);
    expect(canViewStudent(teacher, "student-b")).toBe(false);
    expect(canCreateReferral(teacher, "student-b")).toBe(false);
  });

  it("deniega el expediente al docente aunque tenga al estudiante asignado", () => {
    expect(canViewClinicalRecord({ role: "teacher", assignedStudentIds: ["student-a"] }, "case-a")).toBe(false);
  });

  it("exige asignación clínica para Psicología", () => {
    const psychologist = { role: "psychologist" as const, assignedStudentIds: ["student-a"], assignedCaseIds: ["case-a"] };
    expect(canViewClinicalRecord(psychologist, "case-a")).toBe(true);
    expect(canViewClinicalRecord(psychologist, "case-b")).toBe(false);
  });

  it("separa los métodos de acceso por tipo de usuario", () => {
    expect(isMethodAllowedForRoles("google", ["psychologist"])).toBe(true);
    expect(isMethodAllowedForRoles("email", ["psychologist"])).toBe(false);
    expect(isMethodAllowedForRoles("email", ["guardian"])).toBe(true);
    expect(isMethodAllowedForRoles("google", ["school_admin"])).toBe(false);
  });
});
