import { expect, test } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";

test("login separa métodos y no permite elegir rol", async ({ page }) => {
  await page.goto("/");

  await expect(page.getByRole("heading", { name: /ingresa a tu cuenta/i })).toBeVisible();
  await expect(page.getByRole("button", { name: /google institucional/i })).toBeVisible();
  await expect(page.getByText(/acceso para administradores y familias/i)).toBeVisible();
  await expect(page.locator('select[name="role"]')).toHaveCount(0);
  await expect(page.getByText(/no existe autorregistro público/i)).toBeVisible();
});

test("ruta clínica sin sesión no revela contenido", async ({ page }) => {
  await page.goto("/psicologia/casos/00000000-0000-0000-0000-000000000000");

  await expect(page).toHaveURL(/\?error=session_required/);
  await expect(page.getByRole("heading", { name: /ingresa a tu cuenta/i })).toBeVisible();
  await expect(page.getByText(/inicia sesión para continuar/i)).toBeVisible();
});

test("cabeceras de seguridad se aplican", async ({ request }) => {
  const response = await request.get("/");

  expect(response.status()).toBe(200);
  expect(response.headers()["x-content-type-options"]).toBe("nosniff");
  expect(response.headers()["x-frame-options"]).toBe("DENY");
  expect(response.headers()["content-security-policy"]).toContain("frame-ancestors 'none'");
  expect(response.headers()["strict-transport-security"]).toContain("max-age=31536000");
});

test("API de agenda rechaza solicitudes sin sesión", async ({ request }) => {
  const response = await request.post("/api/availability", {
    data: {
      startsAt: "2099-01-01T09:00:00.000Z",
      endsAt: "2099-01-01T10:00:00.000Z",
      type: "administrative",
      title: "Bloqueo de prueba",
    },
  });

  expect(response.status()).toBe(401);
  await expect(response.json()).resolves.toEqual({ error: "Sesión requerida." });
});

test("notificaciones no exponen datos sin sesión", async ({ page, request }) => {
  await page.goto("/notificaciones");
  await expect(page).toHaveURL(/\?error=session_required/);

  const response = await request.patch("/api/notifications/00000000-0000-0000-0000-000000000000");
  expect(response.status()).toBe(401);
  await expect(response.json()).resolves.toEqual({ error: "Sesión requerida." });
});

test("login no tiene violaciones WCAG A/AA detectables", async ({ page }) => {
  await page.goto("/");
  await expect(page.getByRole("heading", { name: /ingresa a tu cuenta/i })).toBeVisible();
  const results = await new AxeBuilder({ page }).withTags(["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa"]).analyze();
  expect(results.violations).toEqual([]);
});

test("búsqueda global exige sesión", async ({ request }) => {
  const response = await request.get("/api/search?q=estudiante");
  expect(response.status()).toBe(401);
  await expect(response.json()).resolves.toEqual({ error: "Sesión requerida." });
});
