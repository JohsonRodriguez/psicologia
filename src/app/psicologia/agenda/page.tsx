import { PageTitle, StatCard } from "@/components/app-shell";
import { AppointmentManager } from "@/components/appointment-manager";
import { createServerSupabaseClient } from "@/lib/supabase/server";

export default async function AgendaPage() {
  const supabase = await createServerSupabaseClient();
  const now = new Date().toISOString();
  const [{ data: enrollments }, { data: appointments }, { data: blocks }] = await Promise.all([
    supabase.from("enrollments").select("student:students(id,first_name,last_name),grade,section").eq("active", true),
    supabase.from("appointments").select("id,starts_at,ends_at,appointment_type,location,status,student:students(first_name,last_name),appointment_participants(id,display_label,participant_type,attendance_status)").gte("ends_at", now).order("starts_at"),
    supabase.from("availability_blocks").select("id,starts_at,ends_at,block_type,title").gte("ends_at", now).order("starts_at"),
  ]);
  const students = (enrollments ?? []).map((enrollment) => {
    const student = enrollment.student as unknown as { id: string; first_name: string; last_name: string };
    return { id: student.id, name: `${student.first_name} ${student.last_name}`, grade: `${enrollment.grade} ${enrollment.section}` };
  });
  const list = (appointments ?? []) as unknown as Parameters<typeof AppointmentManager>[0]["appointments"];
  const availability = (blocks ?? []) as unknown as Parameters<typeof AppointmentManager>[0]["blocks"];
  return <>
    <PageTitle eyebrow="Agenda / Calendario" title="Agenda y citas" description="Organiza atenciones, participantes y disponibilidad sin exponer motivos sensibles en recordatorios." />
    <section className="stats-grid"><StatCard icon="calendar" label="Próximas citas" value={list.length} /><StatCard icon="clipboard" label="Bloqueos futuros" value={availability.length} /><StatCard icon="shield" label="Agenda protegida" value="Activa" /></section>
    <AppointmentManager students={students} appointments={list} blocks={availability} />
  </>;
}
