import { AppShell } from "@/components/app-shell";
import { requireAnyRole } from "@/lib/auth";
import { createServerSupabaseClient } from "@/lib/supabase/server";

export default async function PsychologyLayout({children}:{children:React.ReactNode}){const identity=await requireAnyRole(["psychologist","psychology_coordinator"]),name=String(identity.user.email??"Psicología"),initials=name.split("@")[0].split(/[._-]/).map(value=>value[0]?.toUpperCase()).join("").slice(0,2)||"PS",supabase=await createServerSupabaseClient(),{count}=await supabase.from("notifications").select("id",{count:"exact",head:true}).is("read_at",null).gt("expires_at",new Date().toISOString());return <AppShell role="psychologist" profile={{initials,name,title:"Psicología escolar"}} notificationCount={count??0}>{children}</AppShell>}
