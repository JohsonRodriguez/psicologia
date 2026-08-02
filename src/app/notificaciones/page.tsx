import Link from "next/link";
import { NotificationCenter } from "@/components/notification-center";
import { destinationForRoles, requireAnyRole } from "@/lib/auth";
import { createServerSupabaseClient } from "@/lib/supabase/server";

const roles=["psychologist","psychology_coordinator","teacher","guardian","director","school_admin","technical_admin"] as const;
export default async function NotificationsPage(){const identity=await requireAnyRole(roles),supabase=await createServerSupabaseClient(),{data}=await supabase.from("notifications").select("id,category,title,body,action_path,read_at,created_at").gt("expires_at",new Date().toISOString()).order("created_at",{ascending:false}).limit(100);return <main className="portal-placeholder"><section><div className="page-title"><div><p className="eyebrow">Actualizaciones internas</p><h1>Notificaciones</h1><p>Mensajes operativos sin motivos ni notas clínicas.</p></div><Link className="button secondary" href={destinationForRoles(identity.roles)}>Volver</Link></div><NotificationCenter notifications={data??[]}/></section></main>}
