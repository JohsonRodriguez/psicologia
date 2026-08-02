"use client";

import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import { Icon } from "./icons";

type Result={id:string;type:string;title:string;subtitle:string;href:string};

export function GlobalSearch({teacher}:{teacher:boolean}){
  const[query,setQuery]=useState(""),[results,setResults]=useState<Result[]>([]),[loading,setLoading]=useState(false),[open,setOpen]=useState(false),root=useRef<HTMLDivElement>(null);

  useEffect(()=>{
    if(query.trim().length<2)return;
    const controller=new AbortController(),timer=window.setTimeout(async()=>{
      setLoading(true);
      const response=await fetch(`/api/search?q=${encodeURIComponent(query.trim())}`,{signal:controller.signal}),body=await response.json().catch(()=>({results:[]}));
      setResults(response.ok?body.results??[]:[]);setLoading(false);setOpen(true);
    },250);
    return()=>{window.clearTimeout(timer);controller.abort()};
  },[query]);

  useEffect(()=>{function outside(event:MouseEvent){if(!root.current?.contains(event.target as Node))setOpen(false)}document.addEventListener("mousedown",outside);return()=>document.removeEventListener("mousedown",outside)},[]);

  function change(value:string){setQuery(value);if(value.trim().length<2){setResults([]);setLoading(false);setOpen(false)}}

  return <div className="search-box" ref={root}><label className="global-search"><Icon name="search" size={19}/><input aria-label="Buscar" value={query} onChange={event=>change(event.target.value)} onFocus={()=>query.length>=2&&setOpen(true)} placeholder={teacher?"Buscar en mis estudiantes…":"Buscar estudiantes, casos o derivaciones…"} autoComplete="off"/></label>{open&&<div className="search-results" role="listbox" aria-label="Resultados de búsqueda">{loading&&<p>Buscando…</p>}{!loading&&results.map(result=><Link href={result.href} key={result.id} role="option" onClick={()=>setOpen(false)}><span className="badge">{result.type}</span><strong>{result.title}</strong><small>{result.subtitle}</small></Link>)}{!loading&&!results.length&&<p>Sin resultados autorizados.</p>}</div>}</div>;
}
