# Bienestar Estudiantil

Plataforma mono-colegio de Psicología y Bienestar Estudiantil para Lord Byron School, basada en Next.js, TypeScript, PostgreSQL y Supabase.

## Acceso

- Psicología, coordinación y docentes: Google institucional autorizado.
- Familias y administradores: correo y contraseña creados por el colegio.
- MFA TOTP obligatorio para roles sensibles.
- Los roles proceden de `public.user_roles`; nunca de metadatos editables.
- El autorregistro público está deshabilitado.

## Desarrollo y verificación

```bash
npm install
npm run dev
npm run lint
npm run typecheck
npm test
npx playwright install chromium webkit
npm run test:e2e
npm run build
```

La integración continua en `.github/workflows/ci.yml` repite lint, tipos, unidades, build y los recorridos críticos de Playwright en cada `push` y `pull_request`. La matriz de cobertura funcional y de seguridad está en `docs/TRACEABILITY.md`.

Pruebas SQL transaccionales disponibles:

- `supabase/tests/authorization_matrix.sql`: fronteras RLS por rol, cierre anual, intervención y sesiones revocadas.
- `supabase/tests/session_revocation.sql`: revocación global y auditoría.
- `supabase/tests/audit_integrity.sql`: contexto e inmutabilidad del registro.
- `supabase/tests/security_inventory.sql`: tablas sin RLS y permisos RPC anónimos.

Todas las pruebas SQL terminan con `ROLLBACK` y usan datos ficticios.

## Variables

Copiar `.env.example` a `.env.local` o `.env.production.local`. La llave `SUPABASE_SERVICE_ROLE_KEY` se usa exclusivamente en rutas de servidor y nunca lleva el prefijo `NEXT_PUBLIC_`.

Las firmas externas requieren configurar en el servidor:

- `RESEND_API_KEY`
- `EMAIL_FROM`
- `SIGNATURE_OTP_SECRET`

Sin estas variables, el sistema rechaza la solicitud de OTP con un error explícito y no simula el envío.

## Módulos

- Administración académica, años, niveles, grados, secciones, matrículas, usuarios y relaciones familiares.
- Portales separados para Psicología, docentes y familias.
- Búsqueda global limitada por RLS: estudiantes propios para docentes y alcance vigente para Psicología.
- Derivaciones, casos, transferencias, acceso excepcional, atenciones y agenda con participantes, disponibilidad y prevención de conflictos.
- Planes de intervención con objetivos, acciones, responsables y progreso histórico.
- Evaluaciones autorizadas, consentimientos y revisión profesional.
- Reuniones, compromisos, formularios y mensajes familiares.
- Notificaciones internas por destinatario, sin motivos clínicos, con estado de lectura y vencimiento.
- Documentos privados, versiones SHA-256, solicitudes de firma OTP y comprobantes.
- Reportes agregados con umbral de privacidad, marca de agua y vencimiento.
- Auditoría inmutable con actor, roles, sesión, IP y agente de usuario.

## Producción

La aplicación se ejecuta como servicio de usuario en `127.0.0.1:3001`; Nginx publica HTTPS en `https://psicologia.myliteracyhub.com/`.

```bash
env PATH=/home/johnson/.nvm/versions/node/v24.18.1/bin:/usr/local/bin:/usr/bin:/bin npm run build
systemctl --user restart bienestar-estudiantil.service
systemctl --user is-active bienestar-estudiantil.service
```

## Respaldo y recuperación

Objetivos operativos provisionales para el piloto: RPO de 24 horas y RTO de 4 horas. Deben ser aprobados por Dirección/TI antes de cargar datos reales y complementados con una copia cifrada fuera del VPS.

`deploy/backup-bienestar.sh` genera un `pg_dump` lógico, un archivo de Storage, checksums y manifiesto en `/home/johnson/backups/bienestar`. El timer ejecuta el respaldo diariamente a las 03:15 UTC.

```bash
systemctl --user status bienestar-backup.timer
deploy/restore-drill.sh /home/johnson/backups/bienestar/AAAAMMDDTHHMMSSZ/postgres.dump
```

El simulacro restaura en una base temporal con nombre controlado, verifica más de 20 tablas públicas y cero tablas sin RLS, y elimina únicamente esa base temporal al terminar. No modifica producción.

## Seguridad operativa

- Cero tablas públicas sin RLS.
- Cero RPC accesibles por `anon`.
- Storage clínico privado y descargas temporales autorizadas.
- Sesiones activas verificadas contra `auth.sessions` para impedir el uso de JWT revocados.
- Logs de aplicación sin notas clínicas, documentos ni tokens.
- Migraciones y pruebas versionadas; secretos excluidos por `.gitignore`.
