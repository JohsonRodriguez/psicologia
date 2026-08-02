import { AppShell } from "@/components/app-shell";
import { requireAnyRole } from "@/lib/auth";
import { createServerSupabaseClient } from "@/lib/supabase/server";

export default async function TeacherLayout({children}:{children:React.ReactNode}){const identity=await requireAnyRole(["teacher"]),name=String(identity.user.email??"Docente"),initials=name.split("@")[0].split(/[._-]/).map(value=>value[0]?.toUpperCase()).join("").slice(0,2)||"DO",supabase=await createServerSupabaseClient(),{count}=await supabase.from("notifications").select("id",{count:"exact",head:true}).is("read_at",null).gt("expires_at",new Date().toISOString());return <AppShell role="teacher" profile={{initials,name,title:"Docente o tutor"}} notificationCount={count??0}>{children}</AppShell>}
