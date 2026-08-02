import { Brand } from "@/components/brand";
import { Icon } from "@/components/icons";
import { LoginForm } from "@/components/login-form";

export default async function LoginPage({ searchParams }: { searchParams: Promise<{ error?: string }> }) {
  const { error } = await searchParams;
  return (
    <main className="login-page">
      <section className="login-hero">
        <Brand compact />
        <div className="hero-copy"><h1>Bienestar<br/>Estudiantil</h1><p>Un espacio seguro para acompañar, orientar y fortalecer a nuestra comunidad educativa.</p><ul><li><Icon name="lock"/> Información protegida</li><li><Icon name="users"/> Acceso según tu función</li><li><Icon name="heart"/> Acompañamiento conectado</li></ul><blockquote>“El bienestar también forma parte del aprendizaje.”</blockquote></div>
        <small>Lord Byron School · Área de Psicología y Bienestar</small>
      </section>
      <section className="login-panel">
        <div className="language">ES⌄</div>
        <LoginForm initialError={error}/>
        <footer>🔒 Conexión segura　 Privacidad　 Términos de uso　 Ayuda　 © 2026 Lord Byron School</footer>
      </section>
    </main>
  );
}
