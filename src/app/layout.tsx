import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Bienestar Estudiantil | Lord Byron School",
  description: "Plataforma segura de Psicología y Bienestar Estudiantil",
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="es">
      <body>{children}</body>
    </html>
  );
}
