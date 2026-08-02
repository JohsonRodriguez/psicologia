\set ON_ERROR_STOP on
begin;

create temp table fixture_ids(key text primary key,id uuid not null);
insert into fixture_ids values
 ('teacher',(select id from public.profiles where email='docente@byron.edu.pe')),
 ('psychologist',(select id from public.profiles where email='jrodriguez@byron.edu.pe'));
insert into fixture_ids select'own_student',e.student_id from public.enrollments e join public.teacher_assignments ta on ta.academic_year_id=e.academic_year_id and ta.education_level=e.education_level and ta.grade=e.grade and ta.section=e.section where ta.teacher_id=(select id from fixture_ids where key='teacher')and e.active limit 1;
insert into fixture_ids select'foreign_student',s.id from public.students s where s.id<>(select id from fixture_ids where key='own_student')limit 1;
insert into fixture_ids values('guardian',gen_random_uuid()),('director',gen_random_uuid()),('technical',gen_random_uuid()),('school_admin',gen_random_uuid());
insert into fixture_ids values('teacher_session',gen_random_uuid()),('psychologist_session',gen_random_uuid()),('guardian_session',gen_random_uuid()),('director_session',gen_random_uuid()),('technical_session',gen_random_uuid()),('school_admin_session',gen_random_uuid());
insert into auth.users(id,aud,role,email,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at)select id,'authenticated','authenticated',key||'@rls.test',now(),'{}','{}',now(),now()from fixture_ids where key in('guardian','director','technical','school_admin');
insert into public.profiles(id,display_name,email)select id,'Fixture '||key,key||'@rls.test'from fixture_ids where key in('guardian','director','technical','school_admin');
insert into public.user_roles(user_id,role)values((select id from fixture_ids where key='guardian'),'guardian'),((select id from fixture_ids where key='director'),'director'),((select id from fixture_ids where key='technical'),'technical_admin'),((select id from fixture_ids where key='school_admin'),'school_admin');
insert into auth.sessions(id,user_id,created_at,updated_at,aal)values
 ((select id from fixture_ids where key='teacher_session'),(select id from fixture_ids where key='teacher'),now(),now(),'aal1'),
 ((select id from fixture_ids where key='psychologist_session'),(select id from fixture_ids where key='psychologist'),now(),now(),'aal2'),
 ((select id from fixture_ids where key='guardian_session'),(select id from fixture_ids where key='guardian'),now(),now(),'aal1'),
 ((select id from fixture_ids where key='director_session'),(select id from fixture_ids where key='director'),now(),now(),'aal2'),
 ((select id from fixture_ids where key='technical_session'),(select id from fixture_ids where key='technical'),now(),now(),'aal2'),
 ((select id from fixture_ids where key='school_admin_session'),(select id from fixture_ids where key='school_admin'),now(),now(),'aal2');
insert into public.guardian_relationships(guardian_id,student_id,relationship,verified_at)values((select id from fixture_ids where key='guardian'),(select id from fixture_ids where key='own_student'),'Apoderado de prueba',now());
with inserted as(insert into public.cases(student_id,opened_by,opening_reason,status)values((select id from fixture_ids where key='own_student'),(select id from fixture_ids where key='psychologist'),'Caso ficticio para matriz de autorización','assessment')returning id)insert into fixture_ids select'assigned_case',id from inserted;
insert into public.case_assignments(case_id,psychologist_id,responsibility,assigned_by)values((select id from fixture_ids where key='assigned_case'),(select id from fixture_ids where key='psychologist'),'primary',(select id from fixture_ids where key='psychologist'));
with inserted as(insert into public.intervention_plans(case_id,title,general_objective,status,starts_on,created_by)values((select id from fixture_ids where key='assigned_case'),'Plan ficticio','Objetivo general ficticio para pruebas de autorización','active',current_date,(select id from fixture_ids where key='psychologist'))returning id)insert into fixture_ids select'intervention_plan',id from inserted;
with inserted as(insert into public.intervention_objectives(plan_id,description,indicator,status)values((select id from fixture_ids where key='intervention_plan'),'Objetivo específico ficticio','Indicador ficticio','in_progress')returning id)insert into fixture_ids select'intervention_objective',id from inserted;
with inserted as(insert into public.assessment_applications(case_id,instrument_name,respondent,status,assigned_by)values((select id from fixture_ids where key='assigned_case'),'Instrumento ficticio','student','assigned',(select id from fixture_ids where key='psychologist'))returning id)insert into fixture_ids select'assessment_application',id from inserted;
with inserted as(insert into public.cases(student_id,opened_by,opening_reason,status)values((select id from fixture_ids where key='foreign_student'),(select id from fixture_ids where key='psychologist'),'Caso ajeno ficticio para prueba de denegación','assessment')returning id)insert into fixture_ids select'unassigned_case',id from inserted;
insert into public.clinical_documents(case_id,student_id,title,category,storage_path,mime_type,size_bytes,visibility,uploaded_by,shared_at)values
 ((select id from fixture_ids where key='assigned_case'),(select id from fixture_ids where key='own_student'),'Documento familiar ficticio','Prueba','rls/family.pdf','application/pdf',1,'guardian',(select id from fixture_ids where key='psychologist'),now()),
 ((select id from fixture_ids where key='assigned_case'),(select id from fixture_ids where key='own_student'),'Documento clínico ficticio','Prueba','rls/clinical.pdf','application/pdf',1,'clinical',(select id from fixture_ids where key='psychologist'),null);
insert into public.emergency_access_requests(case_id,requester_id,reason,requested_until,approved_until,status,urgency_category)values((select id from fixture_ids where key='unassigned_case'),(select id from fixture_ids where key='psychologist'),'Acceso vencido usado exclusivamente en prueba RLS',now()-interval'2 hours',now()-interval'1 hour','approved','continuidad_urgente');
insert into public.meeting_records(case_id,student_id,title,scheduled_at,shared_summary,shared_at,created_by)values
 ((select id from fixture_ids where key='assigned_case'),(select id from fixture_ids where key='own_student'),'Reunión compartida',now(),'Resumen familiar ficticio',now(),(select id from fixture_ids where key='psychologist')),
 ((select id from fixture_ids where key='assigned_case'),(select id from fixture_ids where key='own_student'),'Reunión clínica interna',now(),null,null,(select id from fixture_ids where key='psychologist'));
insert into public.commitments(case_id,student_id,title,description,audience,responsible_label,created_by)values
 ((select id from fixture_ids where key='assigned_case'),(select id from fixture_ids where key='own_student'),'Compromiso familiar','Descripción familiar ficticia','guardian','Apoderado',(select id from fixture_ids where key='psychologist')),
 ((select id from fixture_ids where key='assigned_case'),(select id from fixture_ids where key='own_student'),'Compromiso docente','Descripción docente ficticia','teacher','Docente',(select id from fixture_ids where key='psychologist'));
insert into public.family_form_requests(case_id,student_id,guardian_id,title,questions,assigned_by)values((select id from fixture_ids where key='assigned_case'),(select id from fixture_ids where key='own_student'),(select id from fixture_ids where key='guardian'),'Formulario ficticio','["Pregunta ficticia"]',(select id from fixture_ids where key='psychologist'));
insert into public.family_messages(student_id,case_id,sender_id,recipient_id,subject,body)values((select id from fixture_ids where key='own_student'),(select id from fixture_ids where key='assigned_case'),(select id from fixture_ids where key='psychologist'),(select id from fixture_ids where key='guardian'),'Mensaje ficticio','Contenido no clínico');
grant select,insert,update on fixture_ids to authenticated;

set local role authenticated;

select set_config('request.jwt.claims',jsonb_build_object('sub',(select id from fixture_ids where key='teacher'),'role','authenticated','aal','aal1','session_id',(select id from fixture_ids where key='teacher_session'))::text,true);
do $$begin
 if not exists(select 1 from public.students where id=(select id from fixture_ids where key='own_student'))then raise exception'Teacher own student should be visible';end if;
 if exists(select 1 from public.students where id=(select id from fixture_ids where key='foreign_student'))then raise exception'Teacher foreign student leaked';end if;
 if exists(select 1 from public.cases)then raise exception'Teacher saw clinical cases';end if;
 if exists(select 1 from public.session_records)then raise exception'Teacher saw clinical sessions';end if;
 if exists(select 1 from public.availability_blocks)or exists(select 1 from public.appointment_participants)then raise exception'Teacher saw psychology agenda internals';end if;
 if(select count(*)from public.commitments)<>1 then raise exception'Teacher pedagogical commitment scope failed';end if;
 if exists(select 1 from public.meeting_records)or exists(select 1 from public.family_form_requests)or exists(select 1 from public.family_messages)then raise exception'Teacher saw family-private collaboration data';end if;
end $$;

select set_config('request.jwt.claims',jsonb_build_object('sub',(select id from fixture_ids where key='psychologist'),'role','authenticated','aal','aal2','session_id',(select id from fixture_ids where key='psychologist_session'))::text,true);
do $$begin
 if not exists(select 1 from public.cases where id=(select id from fixture_ids where key='assigned_case'))then raise exception'Assigned psychologist lost case';end if;
 if exists(select 1 from public.cases where id=(select id from fixture_ids where key='unassigned_case'))then raise exception'Unassigned case leaked or expired emergency remained active';end if;
 if(select count(*)from public.meeting_records)<>2 or(select count(*)from public.commitments)<>2 or(select count(*)from public.family_form_requests)<>1 or(select count(*)from public.family_messages)<>1 then raise exception'Psychologist collaboration scope failed';end if;
 perform public.add_intervention_action((select id from fixture_ids where key='intervention_plan'),(select id from fixture_ids where key='intervention_objective'),'Acción ficticia','Descripción de acción ficticia','', 'Estudiante','student','Semanal',current_date+7);
 perform public.record_intervention_progress((select id from fixture_ids where key='intervention_objective'),40,'Avance ficticio documentado para la prueba','Sesión de prueba');
 if(select count(*)from public.intervention_actions)<>1 or(select count(*)from public.intervention_progress_entries)<>1 then raise exception'Intervention actions or progress failed';end if;
 insert into fixture_ids values('assessment_response',public.record_assessment_response((select id from fixture_ids where key='assessment_application'),' {"respuesta_1":"dato clínico ficticio"}'::jsonb,'paper_transcription'));
 perform public.review_assessment_response((select id from fixture_ids where key='assessment_response'),'Interpretación profesional ficticia para validar aislamiento','{"indicador":42}'::jsonb,'reviewed');
 if(select count(*)from public.assessment_responses)<>1 or(select count(*)from public.assessment_reviews)<>1 then raise exception'Assessment response or review failed';end if;
 insert into fixture_ids values('availability_block',public.create_availability_block('2099-01-01 09:00+00','2099-01-01 10:00+00','administrative','Bloqueo ficticio de matriz'));
 begin
  perform public.create_appointment((select id from fixture_ids where key='own_student'),null,'2099-01-01 09:15+00','2099-01-01 09:45+00','Prueba de conflicto','Consultorio','Objetivo ficticio');
  raise exception'Appointment inside availability block was accepted';
 exception when others then
  if sqlerrm='Appointment inside availability block was accepted'then raise;end if;
 end;
 insert into fixture_ids values('matrix_appointment',public.create_appointment((select id from fixture_ids where key='own_student'),null,'2099-01-02 09:00+00','2099-01-02 09:45+00','Seguimiento ficticio','Consultorio','Objetivo ficticio'));
 perform public.add_appointment_participant((select id from fixture_ids where key='matrix_appointment'),'guardian','Apoderado ficticio',null);
 if(select count(*)from public.availability_blocks where id=(select id from fixture_ids where key='availability_block'))<>1 then raise exception'Availability block unavailable to owner';end if;
 if(select count(*)from public.appointment_participants where appointment_id=(select id from fixture_ids where key='matrix_appointment'))<>2 then raise exception'Appointment participant registration failed';end if;
end $$;

select set_config('request.jwt.claims',jsonb_build_object('sub',(select id from fixture_ids where key='teacher'),'role','authenticated','aal','aal1','session_id',(select id from fixture_ids where key='teacher_session'))::text,true);
do $$begin if exists(select 1 from public.assessment_responses)or exists(select 1 from public.assessment_reviews)then raise exception'Teacher saw raw assessment data';end if;end $$;

select set_config('request.jwt.claims',jsonb_build_object('sub',(select id from fixture_ids where key='guardian'),'role','authenticated','aal','aal1','session_id',(select id from fixture_ids where key='guardian_session'))::text,true);
do $$begin
 if(select count(*)from public.get_my_family_students())<>1 then raise exception'Guardian relationship scope failed';end if;
 if(select count(*)from public.notifications where category='appointment')<>1 then raise exception'Guardian appointment notification missing';end if;
 if exists(select 1 from public.notifications where lower(title||' '||body)~'(ansiedad|psicol|diagn[oó]stico|motivo cl[ií]nico)')then raise exception'Notification exposed sensitive wording';end if;
 perform public.mark_notification_read((select id from public.notifications where category='appointment' limit 1));
 if exists(select 1 from public.notifications where category='appointment'and read_at is null)then raise exception'Notification read state failed';end if;
 if exists(select 1 from public.cases)then raise exception'Guardian saw clinical case';end if;
 if(select count(*)from public.clinical_documents)<>1 then raise exception'Guardian document sharing scope failed';end if;
 if exists(select 1 from public.assessment_responses)or exists(select 1 from public.assessment_reviews)then raise exception'Guardian saw raw assessment data';end if;
 if exists(select 1 from public.availability_blocks)or exists(select 1 from public.appointment_participants)then raise exception'Guardian saw psychology agenda internals';end if;
 if(select count(*)from public.meeting_records)<>1 or(select count(*)from public.commitments)<>1 or(select count(*)from public.family_form_requests)<>1 or(select count(*)from public.family_messages)<>1 then raise exception'Guardian collaboration scope failed';end if;
end $$;

select set_config('request.jwt.claims',jsonb_build_object('sub',(select id from fixture_ids where key='director'),'role','authenticated','aal','aal2','session_id',(select id from fixture_ids where key='director_session'))::text,true);
do $$declare report jsonb;begin
 select public.get_institutional_report(current_date-30,current_date,5)into report;if report is null then raise exception'Director report unavailable';end if;
 if exists(select 1 from public.cases)or exists(select 1 from public.session_records)then raise exception'Director saw individual clinical data';end if;
 if exists(select 1 from public.assessment_responses)or exists(select 1 from public.assessment_reviews)then raise exception'Director saw raw assessment data';end if;
 if exists(select 1 from public.availability_blocks)or exists(select 1 from public.appointment_participants)then raise exception'Director saw individual agenda internals';end if;
 if exists(select 1 from public.meeting_records)or exists(select 1 from public.commitments)or exists(select 1 from public.family_form_requests)or exists(select 1 from public.family_messages)then raise exception'Director saw family collaboration data';end if;
end $$;

select set_config('request.jwt.claims',jsonb_build_object('sub',(select id from fixture_ids where key='technical'),'role','authenticated','aal','aal2','session_id',(select id from fixture_ids where key='technical_session'))::text,true);
do $$begin
 if exists(select 1 from public.cases)or exists(select 1 from public.session_records)or exists(select 1 from public.clinical_documents)or exists(select 1 from public.meeting_records)or exists(select 1 from public.commitments)or exists(select 1 from public.family_form_requests)or exists(select 1 from public.family_messages)or exists(select 1 from public.assessment_responses)or exists(select 1 from public.assessment_reviews)or exists(select 1 from public.availability_blocks)or exists(select 1 from public.appointment_participants)or exists(select 1 from public.notifications)then raise exception'Technical admin saw clinical, assessment, family, agenda or notification data';end if;
end $$;

select set_config('request.jwt.claims',jsonb_build_object('sub',(select id from fixture_ids where key='school_admin'),'role','authenticated','aal','aal2','session_id',(select id from fixture_ids where key='school_admin_session'))::text,true);
do $$declare active_year uuid;case_count integer;assignment_count integer;result jsonb;begin
 if(select count(*)from public.education_levels)<>3 then raise exception'School admin academic structure unavailable';end if;
 select id into active_year from public.academic_years where active;
 select count(*)into case_count from public.cases;
 select count(*)into assignment_count from public.case_assignments where valid_until is null;
 select public.admin_close_academic_year(active_year,'Cierre anual ficticio para validar invariancia clínica','CERRAR AÑO')into result;
 if(select count(*)from public.cases)<>case_count or(select count(*)from public.case_assignments where valid_until is null)<>assignment_count then raise exception'Annual closure modified clinical cases or responsibilities';end if;
 if coalesce((result->>'clinicalCasesChanged')::integer,-1)<>0 then raise exception'Annual closure result is unsafe';end if;
end $$;

reset role;
delete from auth.sessions where id=(select id from fixture_ids where key='psychologist_session');
set local role authenticated;
select set_config('request.jwt.claims',jsonb_build_object('sub',(select id from fixture_ids where key='psychologist'),'role','authenticated','aal','aal2','session_id',(select id from fixture_ids where key='psychologist_session'))::text,true);
do $$begin
 if exists(select 1 from public.cases)then raise exception'Revoked session retained clinical access';end if;
end $$;
reset role;
rollback;
\echo AUTHORIZATION_MATRIX_OK
