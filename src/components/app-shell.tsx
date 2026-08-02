"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { Brand } from "./brand";
import { Icon } from "./icons";
import { GlobalSearch } from "./global-search";

type ShellRole = "psychologist" | "teacher";
type Profile = { initials: string; name: string; title: string };

const psychologistNav = [
  ["Inicio", "/psicologia", "home"], ["Estudiantes", "/psicologia/estudiantes", "users"],
  ["Derivaciones", "/psicologia/derivaciones", "referral"], ["Casos", "/psicologia/casos", "folder"],
  ["Agenda", "/psicologia/agenda", "calendar"], ["Intervenciones", "/psicologia/casos", "heart"],
  ["Reportes", "/psicologia/reportes", "chart"], ["Auditoría", "/psicologia/auditoria", "settings"],
] as const;
const teacherNav = [
  ["Inicio", "/docente", "home"], ["Mis estudiantes", "/docente/estudiantes", "users"],
  ["Derivaciones", "/docente/derivaciones/nueva", "referral"], ["Recomendaciones", "/docente", "heart"],
  ["Reuniones", "/docente", "calendar"],
] as const;

export function AppShell({ role, profile, notificationCount = 0, children }: { role:ShellRole;profile:Profile;notificationCount?:number;children:React.ReactNode }) {
  const pathname=usePathname(),isTeacher=role==="teacher",nav=isTeacher?teacherNav:psychologistNav;
  return <div className="app-frame"><aside className="sidebar"><Brand/><nav aria-label="Navegación principal">{nav.map(([label,href,icon])=>{const active=pathname===href||(href.includes("derivaciones")&&pathname.includes("derivaciones"));return <Link key={label} className={active?"active":""} href={href}><Icon name={icon}/><span>{label}</span></Link>})}</nav><div className="side-profile"><span className="avatar">{profile.initials}</span><div><strong>{profile.name}</strong><small>{profile.title}</small></div></div></aside><section className="app-content"><header className="topbar"><Link href={isTeacher?"/docente":"/psicologia"} className="product-name">Bienestar Estudiantil</Link><GlobalSearch teacher={isTeacher}/><Link className="icon-button" href="/notificaciones" aria-label={`Notificaciones: ${notificationCount} sin leer`}><Icon name="bell"/>{notificationCount>0&&<span>{notificationCount>99?"99+":notificationCount}</span>}</Link><div className="top-profile"><span className="avatar">{profile.initials}</span><div><strong>{profile.name}</strong><small>{profile.title}</small></div></div></header><main>{children}</main></section></div>;
}

export function PageTitle({eyebrow,title,description,actions}:{eyebrow?:string;title:string;description?:string;actions?:React.ReactNode}){return <div className="page-title"><div>{eyebrow&&<p className="eyebrow">{eyebrow}</p>}<h1>{title}</h1>{description&&<p>{description}</p>}</div>{actions&&<div className="page-actions">{actions}</div>}</div>}
export function Button({children,variant="primary",href}:{children:React.ReactNode;variant?:"primary"|"secondary"|"danger";href?:string}){const className=`button ${variant}`;return href?<Link className={className} href={href}>{children}</Link>:<button className={className}>{children}</button>}
export function StatCard({icon,label,value,detail}:{icon:string;label:string;value:string|number;detail?:string}){return <article className="stat-card"><span className="stat-icon"><Icon name={icon}/></span><div><small>{label}</small><strong>{value}</strong>{detail&&<em>{detail}</em>}</div></article>}
export function Badge({children,tone="green"}:{children:React.ReactNode;tone?:"green"|"red"|"amber"|"blue"|"gray"}){return <span className={`badge ${tone}`}>{children}</span>}
