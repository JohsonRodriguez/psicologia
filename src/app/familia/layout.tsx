import Link from "next/link";
import { requireAnyRole } from "@/lib/auth";
import { createServerSupabaseClient } from "@/lib/supabase/server";

export default async function FamilyLayout({children}:{children:React.ReactNode}){await requireAnyRole(["guardian"]);const supabase=await createServerSupabaseClient(),{count}=await supabase.from("notifications").select("id",{count:"exact",head:true}).is("read_at",null).gt("expires_at",new Date().toISOString());return <><nav className="family-nav" aria-label="Portal familiar"><Link href="/familia">Inicio</Link><Link href="/familia/acompanamiento">Acompañamiento</Link><Link href="/familia/firmas">Firmas</Link><Link href="/notificaciones">Notificaciones{count?` (${count})`:""}</Link></nav>{children}</>}
