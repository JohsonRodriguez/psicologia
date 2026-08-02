import { requireAnyRole } from "@/lib/auth";
export default async function AdministrationLayout({children}:{children:React.ReactNode}){await requireAnyRole(["school_admin","technical_admin"]);return children}
