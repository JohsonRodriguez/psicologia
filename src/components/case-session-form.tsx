"use client";
import { useState } from "react";
import { useRouter } from "next/navigation";

export function CaseSessionForm({caseId,enrollmentId}:{caseId:string;enrollmentId:string}){
  const router=useRouter(),[error,setError]=useState(""),[loading,setLoading]=useState(false),[success,setSuccess]=useState(false);
  async function submit(event:React.FormEvent<HTMLFormElement>){
    event.preventDefault();setLoading(true);setError("");setSuccess(false);
    const form=new FormData(event.currentTarget),participants=String(form.get("participants")??"").split(",").map(x=>x.trim()).filter(Boolean);
    const response=await fetch(`/api/cases/${caseId}/sessions`,{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({enrollmentId,occurredAt:form.get("occurredAt"),sessionType:form.get("sessionType"),summary:form.get("summary"),participants,result:form.get("result"),nextStep:form.get("nextStep")})});
    const result=await response.json().catch(()=>({}));setLoading(false);
    if(!response.ok){setError(result.error??"No se pudo registrar la atención.");return;}
    setSuccess(true);event.currentTarget.reset();router.refresh();
  }
  return <form className="referral-form" onSubmit={submit}>{error&&<div className="login-error">{error}</div>}{success&&<div className="success-message">Atención finalizada y auditada.</div>}<div className="form-grid"><label>Fecha y hora<input name="occurredAt" type="datetime-local" required/></label><label>Tipo<select name="sessionType" required><option>Seguimiento individual</option><option>Entrevista con estudiante</option><option>Entrevista con familia</option><option>Observación</option><option>Coordinación</option></select></label></div><label>Participantes<input name="participants" placeholder="Estudiante, madre, tutor" minLength={3} required/><span className="field-note">Separados por comas.</span></label><label>Resumen confidencial<textarea name="summary" minLength={20} maxLength={10000} required/></label><label>Resultado de la atención<textarea name="result" minLength={3} maxLength={2000} required/></label><label>Próximo paso<textarea name="nextStep" maxLength={1000}/></label><button className="button primary" disabled={loading}>{loading?"Registrando…":"Finalizar atención"}</button></form>;
}
