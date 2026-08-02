"use client";

import { useMemo, useState } from "react";
import type { StudentEnrollment } from "@/lib/referrals";
import { ageFromBirthDate, fullName, initials } from "@/lib/referrals";
import { Badge } from "./app-shell";

export function StudentsTable({ enrollments, scopeLabel }: { enrollments: StudentEnrollment[]; scopeLabel: string }) {
  const [query, setQuery] = useState("");
  const [level, setLevel] = useState("");
  const filtered = useMemo(() => enrollments.filter(({ student, education_level, grade, section }) => {
    const text = `${fullName(student)} ${student.permanent_code} ${grade} ${section}`.toLowerCase();
    return text.includes(query.toLowerCase()) && (!level || education_level === level);
  }), [enrollments, query, level]);
  const levels = [...new Set(enrollments.map(({ education_level })=>education_level))];

  return <section className="card"><div className="card-heading"><div><h2>Estudiantes autorizados</h2><p>{scopeLabel}</p></div><Badge>{filtered.length} visibles</Badge></div><div className="list-tools"><input aria-label="Buscar estudiante" placeholder="Buscar por nombre, código, grado o sección" value={query} onChange={(event)=>setQuery(event.target.value)}/><select aria-label="Filtrar por nivel" value={level} onChange={(event)=>setLevel(event.target.value)}><option value="">Todos los niveles</option>{levels.map((item)=><option key={item}>{item}</option>)}</select></div><div className="table-wrap"><table><thead><tr><th>Estudiante</th><th>Código</th><th>Nivel</th><th>Grado y sección</th><th>Edad</th></tr></thead><tbody>{filtered.map(({ id, student, education_level, grade, section })=><tr key={id}><td className="person"><span className="avatar">{initials(student)}</span><strong>{fullName(student)}</strong></td><td>{student.permanent_code}</td><td>{education_level}</td><td>{grade} {section}</td><td>{ageFromBirthDate(student.birth_date) ?? "—"}</td></tr>)}</tbody></table></div>{!filtered.length && <div className="empty-state"><h3>Sin resultados</h3><p>No hay estudiantes visibles que coincidan con los filtros.</p></div>}</section>;
}
