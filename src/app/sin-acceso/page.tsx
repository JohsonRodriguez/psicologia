import Link from "next/link";

export default function NoAccessPage() {
  return <main className="status-page"><div><h1>Acceso no autorizado</h1><p>Tu cuenta está autenticada, pero no posee un rol vigente para esta sección.</p><Link className="button primary" href="/">Volver al inicio</Link></div></main>;
}
