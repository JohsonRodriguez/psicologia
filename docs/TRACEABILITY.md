# Matriz de trazabilidad v1.3

Estado técnico al 1 de agosto de 2026. La matriz distingue implementación verificable de decisiones institucionales que no pueden resolverse en código.

## Requisitos funcionales

| Requisito | Implementación principal | Evidencia automatizada | Estado |
|---|---|---|---|
| RF-001–005 | Login separado, autorización por datos, redirección por rol, revocación y MFA | `authorization.test.ts`, `session_revocation.sql`, Playwright | Implementado |
| RF-010–013 | Años, niveles, grados, secciones, matrícula histórica y cierre anual transaccional | `authorization_matrix.sql` | Implementado |
| RF-020–025 | Derivaciones contextuales, solicitud de información, conversión confirmada, historial y cierre/reapertura justificados | `authorization_matrix.sql` | Implementado |
| Búsqueda contextual | Resultados por rol y alcance obtenidos únicamente mediante consultas RLS | Playwright sin sesión y matriz RLS de estudiantes/casos | Implementado |
| RF-030–034 | Expediente clínico por asignación, atenciones auditadas, intervención y recomendaciones revocables | `authorization_matrix.sql`, `audit_integrity.sql` | Implementado |
| Agenda y comunicación | Citas, participantes, disponibilidad, prevención de solapamientos, reprogramación, notificaciones internas por destinatario y textos no clínicos | `authorization_matrix.sql`, Playwright | Implementado |
| RF-040–043 | Catálogo autorizado, consentimiento, respuestas brutas aisladas y revisión profesional | `authorization_matrix.sql` | Implementado |
| RF-050–055 | Versiones SHA-256, OTP limitado, aceptación expresa, evidencia y recibo | Matriz RLS y validaciones de API | Implementado; envío real depende de credenciales de correo |
| RF-060–062 | Indicadores agregados con umbral, exportación auditada, finalidad, vencimiento y marca de agua | Matriz RLS | Implementado |
| Transferencia y acceso excepcional | Asignación temporal, aprobación, vencimiento, revocación, auditoría y revisión posterior | `authorization_matrix.sql` | Implementado |

## Seguridad y no funcionales

| Requisito | Evidencia | Estado |
|---|---|---|
| SEG-001–006 | RLS en todas las tablas públicas; implementaciones privilegiadas en `private`; wrappers invocadores | `security_inventory.sql`, `authorization_matrix.sql` | Verificado |
| SEG-007–010 | Secretos solo servidor, Storage privado, MFA y sesión activa contra `auth.sessions` | Build, matriz y `session_revocation.sql` | Verificado |
| SEG-011 | Auditoría inmutable y auditada con actor, rol, sesión, IP y agente | `audit_integrity.sql` | Verificado |
| SEG-012 | Semillas y pruebas ficticias; variables separadas | Repositorio y `.env.example` | Verificado en código; requiere disciplina operativa |
| SEG-013 | Respaldo diario, checksums y simulacro de restauración | `deploy/backup-bienestar.sh`, `deploy/restore-drill.sh` | Verificado localmente; falta copia cifrada externa |
| SEG-014–015 | Logs minimizados y mensajes externos sin motivo clínico | Revisión de journal y rutas de correo | Verificado |
| RNF-002, 005, 008 | Medición HTTP, matriz de trazabilidad, TypeScript, lint, lockfile, Vitest y Playwright | CI y ejecución de despliegue | Verificado |
| RNF-003–004 | Auditoría Axe WCAG A/AA y recorridos Chromium/WebKit | Playwright | Cobertura automatizada de flujos públicos; la certificación manual sigue siendo institucional |
| RNF-006 | RPO 24 h y RTO 4 h documentados, simulacro aprobado técnicamente | Runbook | Pendiente de aprobación institucional |
| RNF-007 | Interfaz española y fechas `es-PE` | Páginas y componentes | Implementado; zona institucional aún debe confirmarse |
| RNF-009 | Datos ficticios en pruebas | `supabase/seed.sql`, pruebas transaccionales | Verificado |

## Controles ejecutados

- `npm run lint`
- `npm run typecheck`
- `npm test`
- `npm run test:e2e`
- `npm run build`
- `supabase/tests/authorization_matrix.sql`
- `supabase/tests/session_revocation.sql`
- `supabase/tests/audit_integrity.sql`
- `supabase/tests/security_inventory.sql`
- simulacro de restauración con cero tablas públicas sin RLS

## Dependencias externas para piloto real

1. Proveer `RESEND_API_KEY`, `EMAIL_FROM` y `SIGNATURE_OTP_SECRET` para correo y firma OTP reales.
2. Aprobar política de retención, instrumentos/licencias, firma, emergencia, agregación, RPO/RTO y zona horaria.
3. Configurar una copia cifrada fuera del VPS.
4. Conectar un repositorio privado para que GitHub Actions ejecute el CI obligatorio.
5. Obtener las aprobaciones funcional, técnica, de Dirección y legal definidas en la especificación.
