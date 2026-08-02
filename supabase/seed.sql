-- Datos completamente ficticios para el primer incremento demostrable.

insert into public.academic_years (id, year, starts_on, ends_on, active)
values ('10000000-0000-4000-8000-000000000026', 2026, '2026-03-02', '2026-12-18', true)
on conflict (year) do nothing;

insert into public.students (id, permanent_code, first_name, last_name, birth_date)
values
  ('20000000-0000-4000-8000-000000000001', '2026-0214', 'Lucía', 'Mendoza', '2015-04-10'),
  ('20000000-0000-4000-8000-000000000002', '2026-0208', 'Diego', 'Ramos', '2012-08-21'),
  ('20000000-0000-4000-8000-000000000003', '2026-0182', 'Mateo', 'Torres', '2012-01-16'),
  ('20000000-0000-4000-8000-000000000004', '2026-0175', 'Camila', 'Rojas', '2013-06-04'),
  ('20000000-0000-4000-8000-000000000005', '2025-0187', 'Valentina', 'Aguilar', '2012-02-12')
on conflict (permanent_code) do nothing;

insert into public.enrollments (id, student_id, academic_year_id, education_level, grade, section, active)
values
  ('30000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000026', 'Primaria', '6.º', 'B', true),
  ('30000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000026', 'Secundaria', '9.º', 'A', true),
  ('30000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000026', 'Secundaria', '9.º', 'B', true),
  ('30000000-0000-4000-8000-000000000004', '20000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000026', 'Secundaria', '8.º', 'B', true),
  ('30000000-0000-4000-8000-000000000005', '20000000-0000-4000-8000-000000000005', '10000000-0000-4000-8000-000000000026', 'Secundaria', '8.º', 'A', true)
on conflict (student_id, academic_year_id) do nothing;
