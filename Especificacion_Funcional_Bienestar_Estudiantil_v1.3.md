# Bienestar Estudiantil — Especificación funcional v1.3

**Institución:** Lord Byron School  
**Producto:** Plataforma de Psicología y Bienestar Estudiantil  
**Versión:** 1.3  
**Estado:** Borrador mejorado para validación funcional, técnica y legal  
**Fecha base:** 31 de julio de 2026  
**Clasificación:** Uso interno y confidencial

## 1. Objetivo del documento

Este documento define el alcance funcional, las reglas de acceso, los flujos, los requisitos de seguridad y los criterios de aceptación del producto **Bienestar Estudiantil**.

La plataforma permitirá gestionar derivaciones, casos, expedientes psicológicos, citas, atenciones, intervenciones, evaluaciones, compromisos familiares, documentos y reportes institucionales. El sistema separará estrictamente:

- la información clínica confidencial;
- la información pedagógica compartible;
- la información familiar compartible;
- la información administrativa; y
- los indicadores institucionales agregados.

La plataforma no emitirá diagnósticos automáticos, no sustituirá el criterio profesional y no será un canal de emergencias. Las alertas y resultados de cuestionarios serán apoyos organizativos sujetos a revisión humana.

## 2. Principios rectores

1. **Necesidad de conocer:** cada persona accede solo a la información indispensable para su función.
2. **Mínimo privilegio:** ningún rol concede acceso global por sí mismo.
3. **Separación de contextos:** el acceso académico no implica acceso clínico.
4. **Compartición explícita:** compartir un elemento no comparte automáticamente el expediente o caso.
5. **Trazabilidad:** toda operación sensible debe identificar actor, acción, recurso, fecha y resultado.
6. **Inmutabilidad lógica:** los registros finalizados o firmados no se sobrescriben; se versionan.
7. **Historia preservada:** el cambio de año, grado o sección no altera registros anteriores.
8. **Privacidad por diseño:** las interfaces, reportes, correos y exportaciones minimizan datos sensibles.
9. **Decisión profesional:** ninguna prioridad, alerta o puntuación equivale a un diagnóstico.
10. **Denegación por defecto:** toda acción no autorizada expresamente debe rechazarse.

## 3. Glosario

| Término | Definición |
|---|---|
| Derivación | Solicitud documentada de revisión por Psicología. No constituye un caso ni un diagnóstico. |
| Caso | Unidad clínica de trabajo abierta por un profesional autorizado tras revisar una derivación u otra fuente permitida. |
| Expediente | Conjunto confidencial de antecedentes, atenciones, evaluaciones, planes y documentos asociados al estudiante. |
| Atención | Interacción profesional registrada, con fecha, participantes, tipo y resultado. |
| Alcance académico | Autorización vigente sobre nivel, grado, sección o estudiante de Lord Byron School. |
| Asignación clínica | Autorización para acceder y operar sobre un caso específico. |
| Apoderado | Persona con relación vigente, verificada y autorizada respecto de un estudiante. |
| Compartición | Concesión explícita y limitada de acceso a un contenido determinado. |
| Acceso excepcional | Permiso temporal, justificado y auditado para una situación urgente. |
| Dato agregado | Indicador que no permite identificar directa o razonablemente a una persona. |

## 4. Alcance del MVP

### 4.1 Incluido

1. Autenticación y recuperación de acceso.
2. Roles, permisos y alcance contextual por estudiante y caso.
3. Años académicos, niveles, grados, secciones y matrículas de Lord Byron School.
4. Registro permanente de estudiantes, personal y apoderados.
5. Derivaciones y solicitudes de información.
6. Gestión de casos y transferencias.
7. Expediente psicológico confidencial.
8. Agenda, disponibilidad y citas.
9. Atenciones y línea de tiempo.
10. Planes de intervención y seguimiento.
11. Evaluaciones y cuestionarios autorizados.
12. Reuniones, compromisos y firma electrónica por correo.
13. Documentos privados, versiones y comprobantes.
14. Portal limitado para docentes.
15. Portal limitado para familias.
16. Reportes institucionales agregados.
17. Auditoría de accesos y operaciones.

### 4.2 Fuera del MVP

- Aplicaciones móviles nativas.
- Diagnósticos mediante inteligencia artificial.
- Chat o gestión de emergencias.
- Teleconsulta.
- Facturación.
- Autorregistro público.
- Firma digital certificada integrada, salvo aprobación posterior.
- Integración bidireccional con sistemas académicos externos.

### 4.3 Supuestos de trabajo

- El personal utiliza Google Workspace institucional.
- Las familias ingresan únicamente por invitación a un correo verificado.
- La plataforma pertenece exclusivamente a Lord Byron School.
- No se contempla operación multi-colegio, multi-institución ni multi-sede.
- Los niveles, grados y secciones forman parte de una única estructura escolar.
- El estudiante conserva un código permanente.
- Cada año académico genera una matrícula nueva.
- Desarrollo y pruebas utilizan exclusivamente datos ficticios.
- El dominio previsto es `bienestar.byron.edu.pe`, sujeto a confirmación.

## 5. Actores y responsabilidades

### 5.1 Psicólogo

Puede revisar derivaciones dentro de su alcance académico, gestionar casos asignados, registrar atenciones, evaluaciones, planes y documentos, y compartir recomendaciones específicas. No obtiene acceso clínico global por tener el rol.

### 5.2 Coordinador de Psicología

Posee las capacidades del psicólogo dentro de su alcance, asigna profesionales, revisa cargas, autoriza transferencias y accesos excepcionales, y administra catálogos clínicos. No puede alterar silenciosamente registros finalizados o firmados.

### 5.3 Dirección

Consulta información institucional agregada. No accede por defecto a expedientes, notas clínicas, respuestas brutas ni documentos individuales.

### 5.4 Docente o tutor

Consulta solo estudiantes asignados actualmente, crea derivaciones, responde solicitudes y visualiza recomendaciones pedagógicas compartidas expresamente. No accede al expediente ni al estado clínico interno.

### 5.5 Padre o apoderado

Consulta únicamente estudiantes con una relación vigente y verificada. Gestiona citas, formularios, comentarios, compromisos, firmas y documentos familiares compartidos. No accede a notas internas ni información de terceros.

### 5.6 Administrador escolar

Gestiona estructura académica, matrículas, tutores y relaciones familiares. No accede a contenido psicológico.

### 5.7 Administrador técnico

Gestiona configuración técnica, despliegues e incidencias. No posee acceso clínico ordinario. Una elevación excepcional requiere motivo, vigencia, autorización y auditoría.

## 6. Modelo de autorización

La institución no constituye una dimensión de autorización porque todos los datos pertenecen exclusivamente a Lord Byron School. El permiso efectivo será la intersección de:

`identidad + rol + permiso + relación con el estudiante + alcance académico + asignación clínica + confidencialidad + vigencia + estado del recurso + nivel de autenticación`.

### 6.1 Alcance de Psicología

Las asignaciones pueden corresponder a nivel, grado, sección, estudiante, caso, suplencia temporal o supervisión. El alcance académico permite identificar al estudiante y operar derivaciones; la asignación clínica habilita el contenido confidencial del caso.

### 6.2 Reglas obligatorias

- Un psicólogo con alcance sobre Secundaria no puede consultar Primaria sin una asignación adicional vigente.
- Un docente no puede buscar estudiantes fuera de sus asignaciones vigentes.
- Un apoderado no puede crear ni validar unilateralmente su relación con un estudiante.
- El cambio de grado o sección no transfiere ni cierra un caso.
- La pérdida de una asignación revoca el acceso correspondiente; no elimina la auditoría histórica.
- La interfaz debe ocultar acciones no permitidas, pero la base de datos debe rechazarlas igualmente.

### 6.3 Niveles de confidencialidad

| Nivel | Acceso permitido |
|---|---|
| Clínico restringido | Profesional responsable y autorizaciones clínicas explícitas. |
| Equipo psicológico | Integrantes asignados y coordinación autorizada. |
| Pedagógico compartible | Docente o tutor destinatario durante la vigencia indicada. |
| Familiar compartible | Apoderado destinatario y verificado durante la vigencia indicada. |
| Administrativo | Personal autorizado para organización académica. |
| Institucional agregado | Roles institucionales autorizados, sin identificación individual. |

Toda compartición debe registrar recurso, destinatario, finalidad, fecha de inicio, vencimiento, autor y revocación, cuando corresponda.

## 7. Modelo académico e histórico

El estudiante es permanente; la matrícula es anual. Cada registro operativo conservará una referencia a la matrícula o una instantánea controlada de año, grado y sección aplicables en la fecha del evento.

No se reemplazarán datos históricos por la matrícula actual. El cierre del año académico impedirá modificaciones ordinarias y exigirá un procedimiento autorizado para correcciones.

## 8. Flujos y estados

### 8.1 Derivación

Estados permitidos:

`borrador → enviada → en revisión → información solicitada → en evaluación → orientada | convertida a caso | cerrada`

Reglas:

- Solo el autor puede editar un borrador.
- Una derivación enviada deja de ser editable por el docente, salvo devolución explícita.
- La aceptación de una derivación no abre automáticamente un caso.
- Cerrar exige motivo y responsable.
- Convertir a caso exige confirmación, fundamento y profesional responsable.

### 8.2 Caso

Estados permitidos:

`abierto → evaluación → intervención → seguimiento → cerrado`

Estados auxiliares: `transferencia pendiente` y `reapertura pendiente`.

- Un caso cerrado es de solo lectura.
- Reabrir exige motivo, autorización y evento de auditoría.
- Un caso tiene al menos un responsable activo.
- Las transferencias deben evitar periodos sin responsable o dejar constancia explícita de la excepción.

### 8.3 Cita

Estados permitidos:

`propuesta → confirmada → realizada | cancelada | no asistió | reprogramada`

Los correos de cita no incluirán motivos psicológicos sensibles. Reprogramar conserva el historial de la cita anterior.

### 8.4 Documento y firma

Estados del documento:

`borrador → en revisión → bloqueado → enviado a firma → firmado | rechazado | vencido | invalidado`

Un documento bloqueado no se sobrescribe. Cualquier modificación crea una versión nueva e invalida las solicitudes y firmas vinculadas a la versión anterior.

## 9. Requisitos funcionales

### 9.1 Identidad y acceso

- **RF-001:** El personal iniciará sesión con su cuenta institucional autorizada.
- **RF-002:** Las familias ingresarán mediante invitación asociada a un contacto verificado.
- **RF-003:** El sistema redirigirá al usuario a una experiencia acorde con sus roles y permisos.
- **RF-004:** El sistema permitirá revocar sesiones al retirar accesos o detectar riesgo.
- **RF-005:** Las operaciones sensibles exigirán autenticación reciente o MFA, según política.

### 9.2 Gestión académica

- **RF-010:** El administrador escolar gestionará años, niveles, grados, secciones y matrículas de Lord Byron School.
- **RF-011:** Un estudiante tendrá una identidad permanente y cero o una matrícula activa por año.
- **RF-012:** El sistema conservará el contexto académico histórico de cada actuación.
- **RF-013:** El cierre anual no modificará casos clínicos ni sus responsables automáticamente.

### 9.3 Derivaciones y casos

- **RF-020:** El docente podrá crear una derivación solo para un estudiante asignado.
- **RF-021:** Psicología visualizará únicamente derivaciones dentro de su alcance vigente.
- **RF-022:** Psicología podrá solicitar información adicional sin revelar contenido clínico.
- **RF-023:** Convertir una derivación a caso requerirá motivo, confirmación y responsable.
- **RF-024:** El sistema conservará el historial completo de estados y responsables.
- **RF-025:** Cerrar o reabrir un caso requerirá justificación.

### 9.4 Expediente, atenciones e intervención

- **RF-030:** Solo integrantes clínicos autorizados consultarán el expediente.
- **RF-031:** Cada atención registrará fecha, tipo, profesional, participantes, resultado y contexto académico.
- **RF-032:** Registrar, modificar o finalizar una atención generará auditoría.
- **RF-033:** El plan incluirá objetivos, acciones, responsables, fechas y seguimiento.
- **RF-034:** Las recomendaciones pedagógicas o familiares se compartirán como elementos independientes y revocables.

### 9.5 Evaluaciones

- **RF-040:** Solo podrán asignarse instrumentos autorizados y vigentes en el catálogo institucional.
- **RF-041:** El sistema registrará consentimiento cuando sea requerido.
- **RF-042:** Las respuestas brutas serán clínicas y no estarán disponibles para Dirección, docentes ni otros informantes.
- **RF-043:** Toda puntuación o alerta mostrará que requiere interpretación profesional.

### 9.6 Documentos y firma electrónica

- **RF-050:** La solicitud de firma se vinculará a una versión bloqueada e identificada por SHA-256.
- **RF-051:** El firmante verificará un código de un solo uso con vencimiento e intentos limitados.
- **RF-052:** Las casillas de aceptación no estarán preseleccionadas.
- **RF-053:** La evidencia conservará identidad, relación vigente, texto exacto, versión, comentarios, fecha, IP, agente de usuario y sesión.
- **RF-054:** El sistema enviará una copia o comprobante al firmante sin exponer información adicional.
- **RF-055:** Una versión nueva invalidará las firmas de la versión anterior y exigirá una nueva solicitud.

### 9.7 Reportes

- **RF-060:** Dirección accederá solo a indicadores agregados aprobados.
- **RF-061:** Los reportes no incluirán nombres, notas clínicas ni grupos tan pequeños que permitan reidentificación.
- **RF-062:** Toda exportación sensible tendrá responsable, finalidad, vencimiento, marca de agua y auditoría.

## 10. Transferencias y acceso excepcional

### 10.1 Transferencia

Debe registrar caso, profesional anterior, profesional nuevo, motivo, autorizador, inicio, fin del acceso anterior, alcance transferido y confirmación de recepción. Al completarse, el profesional anterior pierde acceso salvo que permanezca como integrante autorizado.

### 10.2 Acceso excepcional

Debe:

1. aceptar solo solicitantes autorizados de Psicología;
2. exigir motivo escrito y categoría de urgencia;
3. limitarse al estudiante, caso y periodo indispensables;
4. expirar automáticamente;
5. auditar cada consulta y operación;
6. notificar inmediatamente a coordinación; y
7. generar una revisión posterior obligatoria.

No podrá utilizarse para sustituir asignaciones regulares ni eliminarse del historial.

## 11. Modelo de datos lógico

### 11.1 Identidad y autorización

`profiles`, `roles`, `permissions`, `user_roles`, `role_permissions`, `access_grants`, `user_sessions`.

### 11.2 Organización académica

`academic_years`, `education_levels`, `grades`, `sections`, `students`, `enrollments`, `staff`, `teacher_assignments`.

### 11.3 Familias

`guardians`, `student_guardians`, `guardian_permissions`, `verified_contacts`.

### 11.4 Psicología

`referrals`, `referral_observations`, `referral_requests`, `cases`, `case_assignments`, `psychologist_scope_assignments`, `case_access_grants`, `case_transfers`, `emergency_access_requests`, `case_status_history`, `session_records`, `intervention_plans`, `intervention_objectives`, `intervention_actions`, `progress_entries`.

### 11.5 Evaluaciones

`assessment_catalog`, `assessment_assignments`, `assessment_responses`, `assessment_reviews`, `consents`.

### 11.6 Agenda y comunicación

`appointments`, `appointment_participants`, `availability_blocks`, `notifications`, `messages`.

### 11.7 Documentos y firma

`meeting_records`, `commitments`, `document_templates`, `documents`, `document_versions`, `signature_requests`, `signature_challenges`, `electronic_signatures`, `document_receipts`.

### 11.8 Control

`audit_events`, `data_exports`, `security_incidents`, `retention_rules`.

### 11.9 Convenciones mínimas

- Identificadores UUID no predecibles.
- Fechas en UTC y presentación según zona institucional.
- Campos `created_at`, `created_by`, `updated_at` donde corresponda.
- Borrado lógico para registros sensibles, con motivo y actor.
- Restricciones e índices que garanticen unicidad, vigencia e integridad referencial.
- Datos clínicos separados de perfiles administrativos cuando sea posible.
- No se añadirá `organization_id`, `school_id`, `tenant_id` ni `campus_id` a las tablas: la instalación es mono-colegio y todos los registros pertenecen a Lord Byron School.
- La identidad institucional se mantendrá como configuración única de la aplicación, no como entidad seleccionable por el usuario.

## 12. Seguridad y privacidad

- **SEG-001:** Toda tabla de un esquema expuesto tendrá RLS habilitado y políticas específicas.
- **SEG-002:** `authenticated` por sí solo no autoriza filas; cada política verificará contexto y pertenencia.
- **SEG-003:** Los roles se controlarán en datos administrados por servidor; nunca en metadatos editables por el usuario.
- **SEG-004:** Las políticas de actualización tendrán condiciones equivalentes de lectura y escritura (`USING` y `WITH CHECK`).
- **SEG-005:** Las vistas expuestas respetarán RLS mediante seguridad del invocador o permanecerán en esquemas no expuestos.
- **SEG-006:** Las funciones privilegiadas estarán en esquemas no expuestos, tendrán permisos mínimos y validarán identidad y alcance explícitamente.
- **SEG-007:** Las llaves privilegiadas nunca se incluirán en el cliente ni en variables públicas de Next.js.
- **SEG-008:** Los documentos psicológicos estarán en almacenamiento privado con rutas no enumerables y descargas temporales autorizadas.
- **SEG-009:** MFA será obligatorio para Psicología, coordinación, Dirección y administradores.
- **SEG-010:** Las sesiones y accesos se revocarán al retirar una asignación o detectar una incidencia.
- **SEG-011:** Se auditarán lecturas clínicas, cambios, descargas, exportaciones, firmas, denegaciones relevantes y accesos excepcionales.
- **SEG-012:** Desarrollo, pruebas y producción estarán separados y usarán datos ficticios fuera de producción.
- **SEG-013:** Existirán copias de seguridad, objetivos de recuperación y simulacros documentados.
- **SEG-014:** Los logs y servicios de observabilidad no almacenarán notas clínicas, tokens ni documentos.
- **SEG-015:** Correos y notificaciones evitarán motivos psicológicos sensibles.

## 13. Auditoría

Cada evento auditable incluirá como mínimo:

- identificador y fecha UTC;
- actor, rol efectivo y sesión;
- acción y resultado;
- tipo e identificador del recurso;
- estudiante o caso relacionado, cuando corresponda;
- IP y agente de usuario para acciones externas sensibles;
- motivo, autorización y vigencia cuando sean requeridos;
- valores anteriores y nuevos solo cuando sea seguro almacenarlos.

La aplicación no permitirá editar ni eliminar eventos de auditoría. El acceso a la auditoría también será auditado.

## 14. Requisitos no funcionales

- **RNF-001 Disponibilidad:** el objetivo y las ventanas de mantenimiento se definirán antes de producción.
- **RNF-002 Rendimiento:** las pantallas principales deberán responder en condiciones normales dentro de objetivos acordados y medidos.
- **RNF-003 Accesibilidad:** la interfaz buscará conformidad WCAG 2.2 AA en flujos principales.
- **RNF-004 Compatibilidad:** se soportarán las dos versiones estables más recientes de Chrome, Edge y Safari.
- **RNF-005 Trazabilidad:** cada requisito del incremento tendrá pruebas asociadas.
- **RNF-006 Recuperación:** RPO y RTO deberán ser aprobados antes de almacenar datos reales.
- **RNF-007 Localización:** interfaz en español, fechas y zona horaria institucional configurables.
- **RNF-008 Calidad:** TypeScript estricto, validación de entradas, dependencias fijadas y lockfile versionado.
- **RNF-009 Privacidad:** no se utilizarán datos productivos en desarrollo, demostraciones o pruebas automatizadas.

## 15. Arquitectura aprobada

- **Aplicación:** Next.js y TypeScript.
- **Interfaz:** Tailwind CSS y sistema de componentes Lord Byron.
- **Backend:** Supabase.
- **Base de datos:** PostgreSQL.
- **Autenticación:** Google para personal; invitación y correo verificado para familias.
- **Autorización:** RBAC, RLS y permisos contextuales.
- **Archivos:** Supabase Storage privado.
- **Procesos sensibles:** rutas de servidor verificadas o Edge Functions con mínimo privilegio.
- **Correo:** Resend inicialmente, mediante una abstracción sustituible.
- **PDF:** React PDF o PDFKit.
- **Firma manuscrita:** Signature Pad como evidencia complementaria, no como único factor.
- **Hosting:** Vercel.
- **Código:** repositorio privado en GitHub y CI obligatorio.
- **Pruebas:** Vitest para unidades/integración y Playwright para recorridos críticos.

## 16. Primer incremento demostrable

### 16.1 Alcance

1. Login con identidades ficticias controladas.
2. Redirección por rol.
3. Año académico activo.
4. Estudiantes y matrículas ficticias de 2026.
5. Creación de derivación por docente.
6. Bandeja de derivaciones de Psicología.
7. Solicitud de información adicional.
8. Conversión confirmada a caso.
9. Expediente resumido.
10. Registro de una atención.
11. Línea de tiempo y auditoría básica.
12. Pruebas de acceso permitido y denegado en interfaz y base de datos.

### 16.2 Historias y criterios de aceptación

#### HU-01 — Docente crea una derivación

**Dado** un docente autenticado y asignado a una sección, **cuando** busca estudiantes, **entonces** solo visualiza los de su asignación vigente. Puede crear y enviar una derivación válida para uno de ellos.

#### HU-02 — Docente intenta consultar un estudiante ajeno

**Dado** un identificador válido de otro estudiante, **cuando** el docente modifica la URL o llama directamente a la API, **entonces** recibe una respuesta denegada y no obtiene datos identificativos ni clínicos.

#### HU-03 — Psicología revisa una derivación

**Dado** un psicólogo con alcance académico vigente, **cuando** abre su bandeja, **entonces** visualiza únicamente derivaciones comprendidas en dicho alcance.

#### HU-04 — Conversión a caso

**Dado** una derivación en revisión, **cuando** Psicología selecciona “Abrir caso”, **entonces** el sistema exige motivo, confirmación y responsable; crea el caso, conserva el vínculo con la derivación y registra la auditoría.

#### HU-05 — Registro de atención

**Dado** un profesional asignado al caso, **cuando** registra una atención válida, **entonces** esta aparece en la línea de tiempo con su contexto académico histórico y se genera un evento de auditoría.

#### HU-06 — Acceso clínico denegado

**Dado** un usuario con rol docente, familia, administrador escolar o técnico, **cuando** intenta leer el expediente mediante interfaz, URL o API, **entonces** la base de datos deniega la consulta y no revela la existencia del contenido.

### 16.3 Definición de terminado

El incremento se considera terminado cuando:

- los criterios anteriores están demostrados con datos ficticios;
- RLS está habilitado y probado en todas las tablas expuestas;
- existe al menos una prueba positiva y una negativa por frontera crítica de acceso;
- lint, comprobación de tipos y pruebas pasan en CI;
- no existen secretos ni datos reales en el repositorio;
- se documenta cómo ejecutar, probar y restablecer el entorno;
- una revisión funcional de Psicología valida el flujo; y
- una revisión técnica valida permisos, auditoría y ausencia de accesos por identificadores manipulados.

## 17. Matriz mínima de pruebas de autorización

| Actor | Acción | Resultado esperado |
|---|---|---|
| Docente asignado | Ver estudiante propio | Permitido, datos limitados. |
| Docente no asignado | Ver estudiante ajeno | Denegado. |
| Docente | Ver expediente | Denegado. |
| Psicólogo con alcance, sin caso | Revisar derivación | Permitido. |
| Psicólogo con alcance, sin asignación clínica | Ver notas del caso | Denegado. |
| Psicólogo asignado | Registrar atención | Permitido y auditado. |
| Apoderado verificado | Ver documento compartido vigente | Permitido. |
| Apoderado no relacionado | Ver estudiante | Denegado. |
| Dirección | Ver indicador agregado aprobado | Permitido. |
| Dirección | Ver nota clínica individual | Denegado. |
| Administrador técnico | Leer tabla clínica | Denegado. |
| Acceso excepcional vencido | Consultar caso | Denegado. |

## 18. Riesgos y mitigaciones

| Riesgo | Mitigación mínima |
|---|---|
| Acceso indebido por ID manipulado | RLS contextual, UUID, pruebas negativas y denegación por defecto. |
| Roles desactualizados en tokens | Sesiones cortas, revocación y comprobación de vigencia en operaciones sensibles. |
| Filtración mediante reportes | Agregación aprobada, umbral mínimo de grupo y revisión de reidentificación. |
| Documentos expuestos | Buckets privados, enlaces temporales y auditoría de descargas. |
| Firma sobre contenido modificado | Versión bloqueada, SHA-256 e invalidación automática. |
| Exposición en logs o correo | Redacción y minimización; prohibición de contenido clínico. |
| Dependencia de proveedor | Abstracciones para correo y almacenamiento de evidencia portable. |
| Interpretación de alertas como diagnóstico | Etiquetas, avisos y revisión profesional obligatoria. |

## 19. Decisiones pendientes

| Decisión | Responsable sugerido | Momento límite |
|---|---|---|
| Nombre definitivo y dominio | Dirección / TI | Antes de piloto. |
| Niveles, grados y volumen | Administración escolar | Antes de cargar datos. |
| Fuente y formato de matrículas | Administración escolar / TI | Antes del incremento de importación. |
| Distribución de Psicología | Coordinación | Antes de probar RLS con usuarios reales. |
| Política de retención y eliminación | Legal / Dirección | Antes de producción. |
| Instrumentos autorizados y licencias | Psicología / Legal | Antes del módulo de evaluaciones. |
| Firma certificada o presencial | Legal / Dirección | Antes del módulo de firmas. |
| Proveedor y remitente de correo | TI / Dirección | Antes de notificaciones externas. |
| Procedimiento de emergencia | Psicología / Dirección | Antes del piloto. |
| Aprobadores de transferencias y excepciones | Dirección / Coordinación | Antes de casos reales. |
| RPO, RTO y ventanas de mantenimiento | TI / proveedor | Antes de producción. |
| Umbral mínimo de agregación | Dirección / Legal | Antes de reportes institucionales. |

## 20. Validación y aprobaciones

Antes de producción, el documento y los flujos deberán ser aprobados por:

- Dirección;
- Coordinación de Psicología;
- Administración escolar;
- responsable técnico; y
- asesoría legal o responsable de protección de datos.

Cada aprobación debe registrar nombre, función, versión aprobada, fecha y observaciones.

## 21. Próximo paso recomendado

1. Resolver las decisiones que bloquean el primer incremento.
2. Elaborar el diagrama de entidades y fronteras de confidencialidad.
3. Definir esquema SQL, restricciones e índices.
4. Diseñar las políticas RLS junto con su matriz de pruebas.
5. Crear datos ficticios representativos de todos los roles y denegaciones.
6. Construir el prototipo del primer incremento.
7. Ejecutar revisión funcional, de seguridad y de privacidad antes del piloto.

---

### Control de cambios

| Versión | Cambio |
|---|---|
| 1.1 | Base funcional inicial. |
| 1.2 | Normalización de alcance y versión; incorporación de glosario, principios, estados, requisitos identificables, seguridad verificable, historias de usuario, definición de terminado, matriz de pruebas, riesgos y responsables de decisiones. |
| 1.3 | Simplificación a una única institución: Lord Byron School. Se elimina el modelo de sedes, organizaciones y multi-tenencia. |
