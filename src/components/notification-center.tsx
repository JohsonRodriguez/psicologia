"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";

type Notification = { id:string;category:string;title:string;body:string;action_path:string|null;read_at:string|null;created_at:string };

export function NotificationCenter({ notifications }: { notifications: Notification[] }) {
  const router=useRouter(),[error,setError]=useState("");
  async function markRead(id:string){const response=await fetch(`/api/notifications/${id}`,{method:"PATCH"}),result=await response.json().catch(()=>({}));if(!response.ok)return setError(result.error??"No se pudo actualizar la notificación.");router.refresh()}
  return <section className="card">{error&&<div className="login-error" role="alert">{error}</div>}<div className="card-heading"><h2>Bandeja</h2><span className="badge">{notifications.filter(item=>!item.read_at).length} sin leer</span></div>{notifications.map(item=><article className={`notification-row ${item.read_at?"read":""}`} key={item.id}><span className="stat-icon" aria-hidden="true">{item.read_at?"✓":"•"}</span><div><span className="badge">{item.category}</span><h3>{item.title}</h3><p>{item.body}</p><small>{new Intl.DateTimeFormat("es-PE",{dateStyle:"medium",timeStyle:"short"}).format(new Date(item.created_at))}</small></div><div className="form-actions">{item.action_path&&<Link className="button secondary" href={item.action_path} onClick={()=>void markRead(item.id)}>Abrir</Link>}{!item.read_at&&<button className="button secondary" onClick={()=>markRead(item.id)}>Marcar leída</button>}</div></article>)}{!notifications.length&&<div className="empty-state"><h3>Sin notificaciones</h3><p>Las actualizaciones seguras del colegio aparecerán aquí.</p></div>}</section>;
}
